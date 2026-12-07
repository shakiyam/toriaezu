# shellcheck shell=bash
# Version commands of the installed tools, shared by verify_installation in common.sh and by list.sh

VERSION_KEYS=()
declare -A VERSION_NAMES=()
declare -A VERSION_LINE_NUMBERS=()
declare -A VERSION_COMMANDS=()

# Registers a tool. The key is its install target (install_<key>.sh), and the command also runs the
# helper commands that the installer provides, so that verify_installation checks that they start.
add_version() {
  VERSION_KEYS+=("$1")
  VERSION_NAMES[$1]="$2"
  VERSION_LINE_NUMBERS[$1]="$3"
  VERSION_COMMANDS[$1]="$4"
}

# Prints the version line of the tool; fails if the key is unknown, the command fails, or the line is empty
get_version() {
  local -r key="$1"
  if [[ ! -v VERSION_COMMANDS[$key] ]]; then
    echo "Unknown install target: $key" >&2
    return 1
  fi

  local output
  local line
  if output=$(eval "${VERSION_COMMANDS[$key]}") && line=$(awk "NR==${VERSION_LINE_NUMBERS[$key]}" <<<"$output") && [[ -n "$line" ]]; then
    echo "$line"
  else
    return 1
  fi
}

# Prints the display name and the version line of each tool, separated by a tab; the line is empty if get_version fails
get_versions() {
  local key
  local line
  for key in "${VERSION_KEYS[@]}"; do
    line=$(get_version "$key") || line=''
    printf '%s\t%s\n' "${VERSION_NAMES[$key]}" "$line"
  done
}

# Ordered by display name, ignoring case, because make list shows them in this order
add_version actionlint "actionlint" 1 "actionlint --version"
add_version atuin "atuin" 1 "atuin --version"
add_version bat "bat" 1 "bat --version"
add_version chezmoi "chezmoi" 1 "chezmoi --version"
add_version claude-code "Claude Code" 1 "claude --version && bwrap --version >/dev/null && socat -V >/dev/null"
add_version csvq "csvq" 1 "csvq -v"
add_version delta "delta" 1 "delta --version"
add_version dive "dive" 1 "dive --version"
add_version docker "Docker" 1 "(command -v docker &>/dev/null && docker -v) || (command -v podman &>/dev/null && podman -v)"
add_version docker-compose "Docker Compose" 1 "(command -v docker-compose &>/dev/null && docker-compose -v) || (command -v docker &>/dev/null && docker compose version)"
add_version dtools "Docker Tools" 1 "command -v dcls &>/dev/null && command -v dclogs &>/dev/null && echo 'dcls, dclogs installed'"
add_version dockerfmt "dockerfmt" 1 "dockerfmt version"
add_version dockviz "dockviz" 1 "dockviz -v"
add_version enhancd "enhancd" 1 "command -v fish &>/dev/null && fish -c 'contains babarot/enhancd (fisher list)' && echo 'installed'"
add_version eza "eza" 2 "eza --version"
add_version fd "fd" 1 "fd --version"
add_version fish "fish" 1 "fish --version"
add_version fisher "Fisher" 1 "fish -c 'functions -q fisher' &>/dev/null && fish -c 'fisher -v'"
add_version fzf "fzf" 1 "fzf --version"
add_version git "Git" 1 "git --version"
add_version gh "GitHub CLI" 1 "gh --version"
add_version go "Go Programming Language" 1 "go version"
add_version hadolint "hadolint" 1 "hadolint -v"
add_version herdr "herdr" 1 "herdr --version"
add_version history-cleanup "history-cleanup" 1 "command -v history-cleanup &>/dev/null && echo 'installed'"
add_version hunk "hunk" 1 "hunk --version"
add_version jq "jq" 1 "jq --version"
add_version kubectl "kubectl" 1 "kubectl version --client"
add_version markdownlint-cli2 "markdownlint-cli2" 1 "markdownlint-cli2 --version"
add_version mise "mise" 1 "mise --version"
add_version nfs "NFS" 1 "mount.nfs -V"
add_version node "Node.js" 1 "node -v && npm -v >/dev/null"
add_version oci "OCI CLI" 1 "oci -v"
add_version regctl "regctl" 1 "regctl version"
add_version rg "ripgrep" 1 "rg --version"
add_version ruff "ruff" 1 "ruff --version"
add_version s3fs "s3fs" 1 "s3fs --version"
add_version shellcheck "ShellCheck" 2 "shellcheck -V"
add_version shfmt "shfmt" 1 "shfmt -version"
add_version oomd "systemd-oomd" 1 "oomctl --version"
add_version tmux "tmux" 1 "tmux -V"
add_version trivy "Trivy" 1 "trivy --version"
add_version unzip "UnZip" 1 "unzip -v"
add_version xz "XZ Utils" 1 "xz --version"
add_version yamlfmt "yamlfmt" 1 "yamlfmt -version"
add_version zip "Zip" 2 "zip -v"
add_version zizmor "zizmor" 1 "zizmor --version"
add_version zram "zram-generator" 1 "/usr/lib/systemd/system-generators/zram-generator --version"
