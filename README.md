# infra-ng

[![CI](https://github.com/hyphen-space/infra-ng/actions/workflows/ci.yml/badge.svg)](https://github.com/hyphen-space/infra-ng/actions)

## Overview

This repository is for managing my personal infrastructure.

## Quickstart

Install toolchain and set up the local environment:

```bash
mise install
```

The post-install hook runs `mise run setup`, which:

1. Syncs Python dependencies via `uv sync --frozen`
2. Installs required Ansible collections via `ansible-galaxy`
3. Installs Git pre-commit hooks via `hk`
4. Configures Git SSH commit signing
