# AGENTS.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is the **toriaezu** project - an environment setup tool that automates the installation of various development tools and utilities on Oracle Linux 8/9 and Ubuntu 24.04/26.04 LTS.

## Key Commands

### Build and Installation Commands

- `make help` - Show all available targets and their descriptions
- `make toriaezu` - Install default tools (same as `make base`)
- `make base` / `make dev` / `make container` - Install a tool group (base, development, or container tools)
- `make all` - Install ALL available tools
- `make install_<tool>` - Install a specific tool (e.g., `make install_docker`)
- `make list` - List all available tools

### Development Commands

*Note: Use `make help-dev` to see all development targets*

- `make help-dev` - Show all development targets (also shown in `make help`)
- `make lint` - Run all linting tasks
- `make shellcheck` - Lint shell scripts
- `make shfmt` - Lint shell script formatting
- `make fishlint` - Lint Fish scripts
- `make hadolint` - Lint Dockerfile
- `make test` - Run installation tests in all containers
- `make test-history-cleanup` - Run history-cleanup tests with isolated histories
- `make test-oraclelinux8` - Run installation tests in Oracle Linux 8 container
- `make test-oraclelinux9` - Run installation tests in Oracle Linux 9 container
- `make test-ubuntu24` - Run installation tests in Ubuntu 24.04 container
- `make test-ubuntu26` - Run installation tests in Ubuntu 26.04 container
- `make shell-oraclelinux8` - Open a shell in Oracle Linux 8 test container
- `make shell-oraclelinux9` - Open a shell in Oracle Linux 9 test container
- `make shell-ubuntu24` - Open a shell in Ubuntu 24.04 test container
- `make shell-ubuntu26` - Open a shell in Ubuntu 26.04 test container

## Architecture

### Directory Structure

- `scripts/` - Individual installation scripts for each tool
- `bin/` - Utility scripts (bash or fish) installed to `~/.local/bin` by `install_*.sh`
- `tests/` - Tests for utility scripts, run by `make test-<utility>`
- `Makefile` - Central build orchestration with dependency management
- `provision.sh` - Main entry point that runs `make toriaezu`
- `.github/workflows/ci.yml` - Runs the installation test of each OS on x86_64 GitHub-hosted runners

### Key Design Patterns

1. **Modular Installation**: Each tool has its own `install_*.sh` script in the `scripts/` directory
2. **Dependency Management**: Makefile handles inter-tool dependencies (e.g., dockviz requires Docker and Go, most tools require mise)
3. **Version Management**: Many development tools use mise for consistent version management across environments
4. **Cross-Platform Support**: Scripts detect OS and use appropriate package manager (dnf for Oracle Linux, apt for Ubuntu) for system tools
5. **Tool Groups**: `BASE_TARGETS`, `DEV_TARGETS`, and `CONTAINER_TARGETS` in Makefile list the install targets of each group explicitly; tools in no group are installed individually
6. **Version Commands**: `scripts/version.sh` lists the version command of each install target; `verify_installation` runs it so that an installer fails when its tool does not start, and `make list` shows its output

### Installation Flow

1. User runs `./provision.sh`
2. Script sets up environment and calls `make toriaezu`, or `make` with the given arguments (e.g., `./provision.sh base dev container`)
3. Makefile runs the install targets of the requested groups and their dependencies
4. Each installation script:
   - Checks if required dependencies (like mise) are available
   - Installs using appropriate method:
     - Most tools: via mise, using the registry short name by default, or an explicit backend (`aqua:`, `github:`, `go:`) when the tool is not in the registry or its default build does not run on a target OS (see each `install_*.sh`)
     - System tools: via package manager (dnf/apt)
     - Others (e.g., mise itself, Fisher): direct download
   - Activates mise environment when needed
   - Verifies installation success

### Code Standards

- Shell scripts follow strict bash practices with error handling
- Bash scripts (.sh) use 2-space indentation
- Fish scripts (.fish) use 4-space indentation
- Makefile uses tabs for indentation
- ShellCheck directives used where needed
- Scripts are designed to be idempotent

### Makefile Comment Markers

- `##` - User-facing targets (shown in `make help`)
- `#@` - Developer-facing targets (shown in `make help-dev` only)

### Adding a Supported OS Version

- Add the version to the OS lists in README.md and the Overview above, and add its test container (`docker-compose.yml`, the `test-*`/`shell-*` targets in Makefile and this file, and the matrix in `.github/workflows/ci.yml`)
- Review per-version branches (`git grep -n OS_VERSION`); branches that list versions explicitly die on unknown versions
- `make test` does not reach code that runs only outside containers (guarded by `is_container` in `scripts/common.sh`, e.g. service setup and ARM64 multi-arch emulation in `install_docker.sh`); verify those paths on a real host, including aarch64

## Decisions

- **Tool groups**: `base` is the minimum for every machine; `dev` excludes Docker because some development machines run without containers; `container` holds only tools for operating servers. Tools used rarely, needed only as dependencies, or wanted only on some machines stay in no group
- **VNC server**: `scripts/install_vnc.sh` has no make target and no entry in `scripts/version.sh`, because it has not been tested on the supported OS versions; run it directly
- **Makefile target order**: User-facing targets follow the `make help` reading order (groups, then `list`/`help`/`help-dev`, then `install_*` alphabetically) instead of putting `help` first; developer targets are grouped by category, each aggregate before its parts
- **Test scope**: `make test` checks installation on each OS; tests of utility scripts (`make test-<utility>`) check their logic and run separately
- **Test architectures**: The development host is arm64, so `make test` covers arm64 locally and CI covers x86_64; emulating x86_64 locally is too slow and breaks setuid `sudo`.
- **Compose on podman hosts**: `make test-*` calls the standalone `docker-compose` when present and relies on the shell environment (dotfiles) to point `DOCKER_HOST` at the podman socket, as sibling projects do, instead of setting it in Makefile
- **Podman network backend**: `install_docker.sh` sets netavark system-wide on Oracle Linux, because CNI (the Oracle Linux 8 default) orders DNS servers randomly for containers on multiple networks and breaks name resolution (podman#14262); switching an existing host needs `podman system reset`, which deletes all data, so the script warns instead of resetting
- **cgroup delegation**: `install_docker.sh` delegates `cpu cpuset io memory pids` to users on Oracle Linux 9 so rootless Podman can apply CPU limits, and skips Oracle Linux 8, which uses cgroup v1 by default; the change takes effect only after the user's sessions end, so the script warns instead of restarting `user@.service`
- **zram swap**: `install_zram.sh` uses systemd-zram-generator, configured by a drop-in, and replaces zram-tools, whose settings live in a conffile; it supports only Ubuntu. The sysctl values favor swapping anonymous pages to zram over dropping file pages that must be reread from disk, and disable swap readahead, which gains nothing on zram. A re-run starts the swap instead of restarting it, to avoid paging swapped data back in, so configuration changes apply at the next boot
- **systemd-oomd scope**: `install_oomd.sh` keeps the package defaults, which kill under memory pressure only within `user@.service`, and supports only Ubuntu. systemd-oomd kills a whole leaf cgroup, and processes started from an ssh login (including a terminal multiplexer and every program in its panes) share one session scope, so monitoring `user.slice` would kill them all at once; programs that should be killed individually are started with `systemd-run --user --scope`, which places each in its own scope under `user@.service`. `system.slice` stays unmonitored so that services and containers survive. The script restarts systemd-oomd because, started right after installation, it may not take its D-Bus name
- **Token in test containers**: Containers receive only `MISE_GITHUB_TOKEN`, which CI sets to avoid GitHub API rate limits; local shells export `GITHUB_TOKEN`, so passing that would expose a personal token to every installer
