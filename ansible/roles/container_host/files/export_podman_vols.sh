#!/bin/sh
podman volume export systemd-unifi -o /mnt/misc/podman-vols/unifi.tar
podman volume export systemd-step-ca -o /mnt/misc/podman-vols/stepca.tar
