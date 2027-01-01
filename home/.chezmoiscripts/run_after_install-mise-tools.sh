#!/usr/bin/env bash
set -euo pipefail

# Install the tools declared in ~/.config/mise. This does nothing when all of
# them are installed. scripts/bootstrap-cli.sh installs mise itself.
mise="${HOME}/.local/bin/mise"
export PATH="${XDG_DATA_HOME:-${HOME}/.local/share}/mise/shims:${HOME}/.local/bin:${PATH}"

# Avoid the GitHub API rate limit for unauthenticated requests.
if [ -z "${GITHUB_TOKEN:-}" ] && token="$(gh auth token --hostname github.com 2>/dev/null)"; then
	export GITHUB_TOKEN="${token}"
fi

# Run in the home directory to ignore project-local mise configuration.
"${mise}" --cd "${HOME}" install --yes
"${mise}" --cd "${HOME}" reshim
