#!/bin/sh
set -eu
umask 077

backup_mount=${1:?Step CA backup mount path is required}
backup_source=${2:?Step CA backup NFS source is required}
backup_directory="$backup_mount/podman-vols"
latest_archive="$backup_directory/stepca.tar"

XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
export XDG_RUNTIME_DIR
exec 9>"$XDG_RUNTIME_DIR/step-ca-backup.lock"
if ! flock -n 9; then
    printf '%s\n' 'Another Step CA backup is already running.' >&2
    exit 1
fi

if ! mounted_source=$(findmnt -rn --mountpoint "$backup_mount" --types nfs,nfs4 --output SOURCE) ||
    [ "$mounted_source" != "$backup_source" ]; then
    printf 'Expected Step CA backup export %s at %s.\n' "$backup_source" "$backup_mount" >&2
    exit 1
fi

local_archive=
pending_archive=
restart_step_ca=false
cleanup() {
    status=$?
    trap - EXIT HUP INT TERM
    if "$restart_step_ca" && ! systemctl --user start step-ca.service; then
        status=1
    fi
    rm -f -- "$local_archive" "$pending_archive" || status=1
    exit "$status"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

local_archive=$(mktemp /var/tmp/stepca-backup.XXXXXX)
restart_step_ca=true
systemctl --user stop step-ca.service
podman volume export systemd-step-ca > "$local_archive"
systemctl --user start step-ca.service
restart_step_ca=false

pending_archive=$(mktemp "$backup_directory/.stepca.XXXXXX")
cp -- "$local_archive" "$pending_archive"
mv -fT -- "$pending_archive" "$latest_archive"
