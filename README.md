# dotfiles

[![Installation test](https://github.com/m1yam0t0/dotfiles/actions/workflows/check-installation.yml/badge.svg)](https://github.com/m1yam0t0/dotfiles/actions/workflows/check-installation.yml)

m1yam0t0's dotfiles. managed with [chezmoi](https://github.com/twpayne/chezmoi).

## Repository layout

`.chezmoiroot` selects `home/` as the source state. Only entries in that
directory define files to place in the home directory.

```text
home/                 # dotfiles, chezmoi configuration, and .chezmoiscripts
scripts/              # bootstrap helpers and test scripts
.github/              # CI and repository configuration
.chezmoiroot          # contains: home
```

The bootstrap hook uses the repository's working-tree path to call
`scripts/bootstrap-cli.sh`. Files under `scripts/`, CI configuration, and
repository documentation are outside the source state and are not applied.

## Install

### MacOS, Ubuntu

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io/lb)" -- -b "$HOME/.local/bin" init m1yam0t0 --apply
```

The chezmoi installer places its binary in `~/.local/bin`. A
`read-source-state.pre` hook downloads [mise](https://mise.jdx.dev) and missing
`op` and `gh` binaries to the same directory before secret templates are
evaluated. The hook registers a 1Password account if needed and starts GitHub
browser authentication. chezmoi handles 1Password sign-in when reading secrets,
so the session stays in the process that needs it. Existing installations and
configured accounts are reused.

The regular `home/.chezmoiscripts` then install the packages and update plugins.
The final `run_after_zz_cleanup-bootstrap.sh` removes the initial `chezmoi`, `op`,
and `gh` binaries after verifying that mise installed all three replacements. It
removes only recorded bootstrap binaries whose checksums are unchanged. On
failure, bootstrap files remain for retrying. Future secret reads use mise's `op`
through a small wrapper in the dotfiles state directory, which remains after
binary cleanup. mise itself stays in `~/.local/bin`; update it with
`mise self-update`. Its first version comes from `scripts/mise-checksums.txt` on
every OS.

ZIP files are extracted with `unzip` or Python 3. On Ubuntu, the hook installs
`unzip` with sudo if neither extractor is available. The hook and cleanup support
Linux and macOS on amd64 and arm64; Windows uses the separate setup below.

To resume an interrupted setup, use `~/.local/bin/chezmoi init --apply`.
After successful cleanup, use mise's `chezmoi` for subsequent applies.
Maintainers can use `bash scripts/bootstrap-cli.sh --download-only` to test downloads
without configuring accounts.

After updating an existing checkout from the previous flat layout, run
`chezmoi init --apply` once to regenerate the hook paths in the configuration.
Subsequent updates can use `chezmoi apply` normally.

#### Packages and settings

| What | Where |
| --- | --- |
| CLI tools | `home/dot_config/mise/conf.d/common.toml` |
| CLI tools for private machines | `home/dot_config/mise/conf.d/private.toml` |
| macOS preferences | `home/dot_config/mise/conf.d/macos.toml` |
| macOS apps, git, zsh, and colima | `home/dot_config/homebrew/Brewfile.tmpl` |
| zsh plugins | `home/.chezmoiexternal.toml.tmpl` |
| GitHub CLI extensions | `home/dot_config/gh/extension-list` |

On a machine that is not private, put packages that only it needs in
`~/.config/mise/config.local.toml` and `~/.config/homebrew/Brewfile.local`.
chezmoi does not manage these files there. Homebrew packages that no Brewfile
declares are uninstalled, but only when `Brewfile.local` exists. Create an empty
one if the machine needs no extra packages.

#### Migrating from Nix

Earlier versions used Nix, Home Manager, and nix-darwin. Applying the current
version does not uninstall them. On each existing machine:

1. On a machine that is not private, copy the packages from
   `~/.config/home-manager/packages/local.nix` and `~/.config/nix-darwin/local.nix`
   to the files above. chezmoi keeps both `local.nix` files.
2. Run `chezmoi init --apply`, open a new terminal, and check that
   `mise ls --current` lists no missing tools.
3. Uninstall Nix. This deletes `/nix`, including packages installed by other means:

   ```sh
   sudo darwin-uninstaller # macOS only
   ~/.local/state/nix/profiles/home-manager-bootstrap/bin/home-manager uninstall
   /nix/nix-installer uninstall
   ```

### Windows

winget installs git, the 1Password CLI, and apps. mise is installed
in `~/.local/bin` as on macOS and Linux, and other CLI tools use the same versions in `conf.d/common.toml` as macOS and Linux.

For `sudo`, turn on [Sudo for Windows](https://learn.microsoft.com/windows/sudo/) in
System > Advanced. It needs Windows 11 24H2 or later.

Earlier versions used scoop. On an existing machine, run `chezmoi init --apply`, open
a new terminal, and check that `git`, `op`, and the mise tools work. Then uninstall
the old copies. Check `scoop list` first if you installed other packages with scoop:

```pwsh
scoop uninstall 1password-cli chezmoi delta fd gh mingit neovim ripgrep sudo
```

```pwsh
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
iex "&{$(irm 'https://get.chezmoi.io/ps1')} -b $HOME/.local/bin -- init m1yam0t0 --apply"
rm $HOME/.local/bin/chezmoi.exe
```

On macOS and Linux, `chezmoi apply` installs and upgrades the GitHub CLI
extensions in `~/.config/gh/extension-list`. On Windows, use `gh-ext install` and
`gh-ext upgrade` (`gh-ext.ps1 install` also works).
Both commands use `~/.config/gh/extension-list`, or
`$env:XDG_CONFIG_HOME/gh/extension-list` when `XDG_CONFIG_HOME` is set.
`upgrade` also saves the installed extension repositories back to that list.

## GitHub Actions dependencies

Workflow action dependencies are pinned in `.github/workflows/actions.lock`.
After adding a workflow or changing a `uses:` reference, regenerate and verify
the lockfile, then commit it together with the workflow changes:

```sh
gh actions-lock
gh actions-lock --verify
```

To advance existing locked references to their current upstream commits, use
`gh actions-lock --relock` and review the resulting diff. The verify-lockfile
workflow checks dependencies on pull requests targeting `main` and pushes to
`main` without modifying the lockfile.
