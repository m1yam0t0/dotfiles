#!/usr/bin/env bash
set -euo pipefail

source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf "${test_dir}"' EXIT
bash_command="$(command -v bash)"
script="${source_dir}/home/.chezmoiscripts/run_after_update-packages.sh"
export HOME="${test_dir}/home"
export XDG_CONFIG_HOME="${HOME}/.config"
export UPDATE_TEST_LOG="${test_dir}/calls"
export XDG_DATA_HOME="${HOME}/.local/share"
shims="${XDG_DATA_HOME}/mise/shims"
extensions_dir="${XDG_DATA_HOME}/gh/extensions"
mkdir -p "${shims}" "${XDG_DATA_HOME}/gh" "${test_dir}/nix-store" \
	"${HOME}/.krew" "${HOME}/.local/bin" "${HOME}/.config/gh"
# shellcheck disable=SC2016
printf 'export PATH="%s:${PATH}"\n' "${shims}" >"${HOME}/.zshenv"
# The list has no newline at the end of the file.
printf 'owner/gh-one\nowner/gh-two' >"${XDG_CONFIG_HOME}/gh/extension-list"
printf 'ctx\n' >"${HOME}/.krew/plugins.txt"

printf '#!%s\n' "${bash_command}" >"${test_dir}/mock-command"
cat >>"${test_dir}/mock-command" <<'EOF'
set -euo pipefail
name="${0##*/}"
printf '%s %s\n' "${name}" "$*" >>"${UPDATE_TEST_LOG}"
if [ "${name}" = gh ] && [ "$1 $2" = 'auth status' ]; then
	if [ "${UPDATE_TEST_NEEDS_LOGIN:-0}" = 1 ] && [ ! -e "${UPDATE_TEST_LOG}.authenticated" ]; then
		exit 1
	fi
fi
EOF
for name in gh kubectl-krew nvim; do
	cp "${test_dir}/mock-command" "${shims}/${name}"
	chmod +x "${shims}/${name}"
done

# Home Manager left a link to the read-only Nix store.
ln -s "${test_dir}/nix-store" "${extensions_dir}"

# Only the mise shims contain the tools; the parent PATH has system commands only.
PATH=/usr/bin:/bin "${bash_command}" "${script}"
test "$(cat "${UPDATE_TEST_LOG}")" = \
	$'gh auth status --hostname github.com --active\ngh extension install --force owner/gh-one\ngh extension install --force owner/gh-two\nkubectl-krew install\nkubectl-krew upgrade\nnvim --headless +Lazy! sync +qa'

# The link to the Nix store must be gone, but not its contents.
test ! -L "${extensions_dir}"
test -d "${test_dir}/nix-store"

# Non-private machines do not install krew.
rm "${shims}/kubectl-krew"
: >"${UPDATE_TEST_LOG}"
PATH=/usr/bin:/bin "${bash_command}" "${script}"
test "$(cat "${UPDATE_TEST_LOG}")" = \
	$'gh auth status --hostname github.com --active\ngh extension install --force owner/gh-one\ngh extension install --force owner/gh-two\nnvim --headless +Lazy! sync +qa'

# Authentication is completed by the source-state hook before plugin updates.
export UPDATE_TEST_NEEDS_LOGIN=1
: >"${UPDATE_TEST_LOG}"
status=0
PATH=/usr/bin:/bin "${bash_command}" "${script}" || status=$?
test "${status}" = 1
test "$(cat "${UPDATE_TEST_LOG}")" = 'gh auth status --hostname github.com --active'
unset UPDATE_TEST_NEEDS_LOGIN
echo 'Package update tests passed.'
