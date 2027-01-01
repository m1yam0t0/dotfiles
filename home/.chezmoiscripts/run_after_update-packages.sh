#!/usr/bin/env bash
set -euo pipefail

# load environment variables, including PATH with the tools installed by mise
# shellcheck disable=SC1091
source "${HOME}/.zshenv"

if ! gh auth status --hostname github.com --active >/dev/null 2>&1; then
	echo 'GitHub authentication is required. Run chezmoi init --apply to configure it.' >&2
	exit 1
fi

# GitHub CLI extensions
echo "Update GitHub CLI extensions..."
extensions_dir="${XDG_DATA_HOME:-${HOME}/.local/share}/gh/extensions"
# Home Manager used to link this directory to the read-only Nix store.
if [ -L "${extensions_dir}" ]; then
	rm -- "${extensions_dir}"
fi
while IFS= read -r extension || [ -n "${extension}" ]; do
	if [ -n "${extension}" ]; then
		gh extension install --force "${extension}" </dev/null
	fi
done <"${XDG_CONFIG_HOME:-${HOME}/.config}/gh/extension-list"

# kubectl plugins (mise installs krew as kubectl-krew)
echo "Update kubectl plugins..."
if command -v kubectl-krew >/dev/null 2>&1; then
	kubectl-krew install < "${HOME}/.krew/plugins.txt"
	kubectl-krew upgrade
else
	echo "krew is not installed. Skip kubectl plugin updates."
fi

# neovim
echo "Update neovim plugins..."
nvim --headless "+Lazy! sync" +qa
