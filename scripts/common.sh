#!/bin/bash
set -eEu -o pipefail

# Prevent unbound variable error: mise activate bash references PROMPT_COMMAND under set -u
PROMPT_COMMAND="${PROMPT_COMMAND:-}"

# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/colored_echo.sh"
# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/version.sh"

die() {
  if [[ $# -eq 0 ]]; then
    echo_error "Error: No message specified for die"
    exit 1
  fi

  local -r message="$1"
  local -r exit_code="${2:-1}"
  echo_error "$message"
  exit "$exit_code"
}

get_os_id() {
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "$ID"
}

get_os_version() {
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "$VERSION_ID"
}

# Detects Docker (/.dockerenv), Podman (/run/.containerenv), and cgroup v1 container runtimes
is_container() {
  [[ -f /.dockerenv || -f /run/.containerenv ]] || grep -q 'docker\|lxc' /proc/1/cgroup 2>/dev/null
}

get_github_latest_release() {
  if [[ $# -eq 0 ]]; then
    die "Error: No repository specified for get_github_latest_release"
  fi

  local -r repo="$1"
  # Read the tag from the redirect instead of the REST API, whose unauthenticated rate limit is shared per IP address
  local tag
  if ! tag=$(curl -sSI --proto '=https' --tlsv1.2 "https://github.com/${repo}/releases/latest" \
    | tr -d '\r' \
    | awk -F'/' '/^[Ll]ocation:.*\/releases\/tag\//{print $NF}'); then
    die "Error: Failed to fetch latest release for ${repo}"
  fi
  if [[ -z "$tag" ]]; then
    die "Error: No release found for ${repo}"
  fi
  echo "$tag"
}

should_update_package_index() {
  local -r timestamp_file="/tmp/.toriaezu_apt_update_timestamp"
  local -r update_interval=3600
  local -r sources_list="/etc/apt/sources.list"
  local -r sources_dir="/etc/apt/sources.list.d"
  local -r keyrings_dir="/etc/apt/keyrings"

  if [[ ! -f "$timestamp_file" ]]; then
    return 0
  fi
  if [[ -d "$sources_dir" ]] && [[ -n "$(find "$sources_dir" -newer "$timestamp_file" -print -quit 2>/dev/null)" ]]; then
    echo_info "Repository configuration changed"
    return 0
  fi
  if [[ -d "$keyrings_dir" ]] && [[ -n "$(find "$keyrings_dir" -newer "$timestamp_file" -print -quit 2>/dev/null)" ]]; then
    echo_info "GPG keyrings updated"
    return 0
  fi
  if [[ -f "$sources_list" && "$sources_list" -nt "$timestamp_file" ]]; then
    echo_info "Sources list modified"
    return 0
  fi
  if [[ $(($(date +%s) - $(stat -c %Y "$timestamp_file" 2>/dev/null || echo 0))) -gt $update_interval ]]; then
    echo_info "Package index update interval expired"
    return 0
  fi
  return 1
}

mark_package_index_updated() {
  touch /tmp/.toriaezu_apt_update_timestamp
}

install_package() {
  local -r os_id=$(get_os_id)
  local use_epel=false
  local packages=()

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --epel)
        use_epel=true
        shift
        ;;
      *)
        packages+=("$1")
        shift
        ;;
    esac
  done

  if [[ ${#packages[@]} -eq 0 ]]; then
    die "Error: No packages specified for install_package"
  fi

  case "$os_id" in
    ubuntu)
      if should_update_package_index; then
        echo_info "Updating package index..."
        sudo apt-get update
        mark_package_index_updated
      else
        echo_info "Package index is recent (less than 1 hour old)"
      fi
      sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "${packages[@]}"
      ;;
    ol)
      if [[ "$use_epel" == true ]]; then
        local -r os_version=$(get_os_version)
        local epel_repo=""

        case "$os_version" in
          8*)
            epel_repo="ol8_developer_EPEL"
            ;;
          9*)
            epel_repo="ol9_developer_EPEL"
            ;;
          *)
            die "Error: Unknown Oracle Linux version: $os_version"
            ;;
        esac

        sudo dnf -y --enablerepo="$epel_repo" install "${packages[@]}"
      else
        sudo dnf install -y "${packages[@]}"
      fi
      ;;
    *)
      die "Error: Unsupported OS: $os_id"
      ;;
  esac
}

# Runs the version command of the install target in version.sh, showing its errors if it fails
verify_installation() {
  if [[ $# -eq 0 ]]; then
    die "Error: No install target specified for verify_installation"
  fi

  local -r key="$1"
  local line
  if line=$(get_version "$key"); then
    echo_success "Verification passed: $key runs ($line)"
  else
    die "Error: Verification failed: $key"
  fi
}
