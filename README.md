# garc

**Git Archive** helper for PowerShell and POSIX shells (`bash` / `zsh`). Creates clean `.zip` snapshots of a Git repository in its parent directory (`../`)—either as a lightweight source snapshot or as a full time-capsule backup including `.git` history and submodules.

Status messages and warnings are separated from `stdout`, emitting **only the resolved absolute path** of the generated `.zip` on success so it can be piped directly into tools like [`ferricp`](https://github.com/algono/ferricp).

## Features

- **Two archive modes:**
  - **Code snapshot (default):** Wraps `git archive` to export tracked files at `HEAD` without `.git` history.
  - **Time-capsule mode (`-g` / `--include-git`):** Archives all tracked and untracked (non-ignored) files alongside the full `.git` directory.
- **Submodule support:** Resolves `.gitmodules` paths, collects each submodule's clean file list (honoring its own `.gitignore`), and preserves submodule `.git` pointer files.
- **UTF-8 & encoding safety:**
  - **Shell (`garc.sh`):** Forces `core.quotePath=false` and `zip -UN=UTF8` to preserve accented/non-ASCII filenames.
  - **PowerShell (`garc.ps1`):** Runs a pre-flight check to warn before Windows' native `tar.exe` encounters non-ASCII paths.
- **Pipeline-ready (`stdout`):** Emits only the absolute path of the resulting archive to standard output (automatically falling back to `stderr` for status logs when `stdout` is redirected externally).

## Usage

Run from the root of any Git repository:

```bash
# Create ../<repo-name>.zip (code snapshot only)
garc

# Include full .git history and submodules
garc -g

# Prepend today's date (YYYYMMDD-<repo-name>.zip)
garc -d

# Custom output name or path, overwriting if it already exists
garc -g -d -f my-backup

# Clean up the repository before archiving (note: this is optional and may be destructive),
# overwriting the target archive if it already exists
# (this is my personal preference when I am only keeping 1 backup)
git gc --prune=now && garc -g -f

# Pipe the generated archive path directly into ferricp / fcp
garc -g | ferricp
```

### Flags

| Shell (`garc.sh`) | PowerShell (`garc.ps1`) | Description |
| :--- | :--- | :--- |
| `-g`, `--include-git` | `-g`, `-IncludeGit` | Include `.git` folder, untracked non-ignored files, and submodules |
| `-d`, `--include-date` | `-d`, `-IncludeDate` | Prepend `YYYYMMDD-` to the archive filename |
| `-f`, `--force` | `-f`, `-Force` | Overwrite the target `.zip` if it already exists |
| `[name]` | `[-Name] <string>` | Custom filename or relative/absolute destination path |

## Installation

### PowerShell (Windows)

*Requires Windows 10/11 built-in `tar.exe` when using `-g` / `-IncludeGit`.*

#### Using Scoop

If you use [Scoop](https://scoop.sh/), you can install `garc` directly from the `algono` bucket:

```powershell
scoop bucket add algono https://github.com/algono/scoop-algono
scoop install algono/garc
```

#### Manual install

Place `garc.ps1` in a directory included in your `PATH`, or define an alias in your `$PROFILE`:

```powershell
Set-Alias -Name garc -Value "$HOME\Documents\PowerShell\garc.ps1"
```

### Bash / Zsh (Linux, macOS, WSL)

*Requires `zip` installed when using `-g` / `--include-git`.*

> Note: If you are using my [dotfiles](https://github.com/algono/dotfiles), `setup.sh` already installs `garc` into `~/.local/bin/garc` automatically.

#### Using Nix (Flakes)

If you use [Nix](https://nixos.org/) with Flakes enabled, you can install `garc` directly from this repository:

```bash
# Install into your user profile
nix profile add github:algono/garc

# Or run directly without installing
nix run github:algono/garc
```

To update later:

```bash
nix profile upgrade garc
```

#### Manual install

Place `garc.sh` in a directory included in your `PATH` as `garc` (e.g., `/usr/local/bin` or `~/.local/bin`) and make it executable:

```bash
mkdir -p ~/.local/bin && curl -fsSL https://raw.githubusercontent.com/algono/garc/main/garc.sh -o ~/.local/bin/garc && chmod +x ~/.local/bin/garc
```

Alternatively, you can place `garc.sh` in your home directory and source it from your shell configuration file (`.bashrc` or `.zshrc`):

```sh
[ -f "$HOME/.garc.sh" ] && . "$HOME/.garc.sh"
```

## Development

### How to add to your Scoop bucket

> Note: `garc` is already included in [scoop-algono](https://github.com/algono/scoop-algono), but I leave these instructions here in case you want to add it to your own bucket (or for myself in the future).

1. Copy `garc.json` to your bucket's `bucket/` folder.
2. Run your "Excavate" GitHub Action workflow to automatically update the `version` field in `garc.json`.

## License

[MIT](LICENSE)