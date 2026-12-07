#!/bin/bash
set -eEu -o pipefail

# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

if command -v mise &>/dev/null; then
  eval "$(mise activate bash)"
fi

echo_info 'Installed Software:'
while IFS=$'\t' read -r name line; do
  printf %-30s "$name"
  if [[ -n "$line" ]]; then
    echo "$line"
  else
    echo_warn "not found"
  fi
done < <(get_versions 2>/dev/null)
