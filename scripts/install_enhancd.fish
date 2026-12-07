#!/usr/bin/fish

set script_dir (dirname (status --current-filename))
source "$script_dir/common.fish"

echo_info 'Install enhancd'
functions -q fisher; or die "Error: Function not found: fisher. Run 'make install_fisher'."
command -v fzf &>/dev/null; or die "Error: Command not found: fzf. Run 'make install_fzf'."

fisher install babarot/enhancd

echo_info 'Verify enhancd installation'
functions -q enhancd; or die "Error: Function not found: enhancd"
echo_success 'Verification passed: enhancd is defined'
