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

Place `garc.ps1` in a directory included in your `PATH`, or define an alias in your `$PROFILE`:

```powershell
Set-Alias -Name garc -Value "$HOME\Documents\PowerShell\garc.ps1"
```

*Requires Windows 10/11 built-in `tar.exe` when using `-IncludeGit`.*

### Bash / Zsh (Linux, macOS, WSL)

Source `garc.sh` from your `.bashrc` or `.zshrc` (or `.shared_aliases` if you are using my [dotfiles](https://github.com/algono/dotfiles)) (or place it in your `PATH` to run it directly):

```sh
[ -f "$HOME/.garc.sh" ] && . "$HOME/.garc.sh"
```

*Requires `zip` installed when using `-g` / `--include-git`.*

## License

[MIT](LICENSE)