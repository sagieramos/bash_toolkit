# Bash Functions

A personal Bash function library organized by purpose. The public function names remain compatible with the original library.

## Directory structure

```text
bash-functions/
├── install.sh
├── README.md
└── src/
    ├── load.sh
    ├── lib/
    │   ├── core.sh
    │   └── systemd.sh
    ├── help/bhelp.sh
    ├── files/
    │   ├── finder.sh
    │   ├── media.sh
    │   └── archive.sh
    ├── system/
    |   ├── cron.sh
    │   ├── monitor.sh
    │   ├── processes.sh
    │   ├── packages.sh
    │   └── systemd.sh
    ├── shell/
    │   ├── navigation.sh
    │   ├── history.sh
    │   └── network.sh
    └── git/git.sh
```

The public-function registry in `src/lib/core.sh` is the single source used by `daily_help`.

## Install and update

From this directory, run:

```bash
./install.sh
```

The default destination is `~/.bash_functions`. Re-running the installer stages the update, backs up an existing installation with a timestamp, and avoids adding a duplicate loader line to `~/.bashrc`. The installer also creates a root-level `load.sh` compatibility entry so the required `.bashrc` line loads `src/load.sh`. To choose another destination, use `./install.sh --prefix "$HOME/path/to/bash-functions"`; custom locations can be loaded manually as described below.

Start a new Bash session or reload with `source "$HOME/.bashrc"`.

## Add a function

Add the function to its existing purpose-based module under `src/`, use `_help` for its `-h`/`--help` output, and use `_require_command` for optional executables. Add its public name to `BASH_FUNCTIONS_PUBLIC` in `src/lib/core.sh`. The loader already sources each listed module explicitly; place new code in one of those modules unless a new category is warranted, then add that module once to `src/load.sh`.

## Load manually

```bash
source "$HOME/.bash_functions/src/load.sh"
```

The loader uses paths relative to itself and registers `fh` on `Ctrl-X`, then `Ctrl-R`, only in interactive Bash. Re-sourcing it does not add another binding.

## Uninstall

```bash
./install.sh --uninstall
```

Use `./install.sh --prefix DIR --uninstall` for a custom destination. The default uninstall removes only the exact loader line managed by this installer from `~/.bashrc`.

## Optional dependencies

- `fzf`: interactive file, history, process, Git branch, journal, and systemd selection.
- `rg` (ripgrep): content search in `ftext`.
- `bat` or Ubuntu's `batcat`: highlighted `ftext` previews; `sed` is the fallback.
- `mpv`: media playback in `fmpv`.
- `eza`: enhanced `ll` listing; `ls` is the fallback.
- `xdg-open`: `fopen` desktop launch.
- `wl-copy`, `xclip`, or `xsel`: `fcopy` clipboard support.
- `unzip`, `7z`, and `unrar`: extraction of those archive formats. Standard `tar`, `gunzip`, and `bunzip2` handle the other supported formats.
- `systemctl`, `journalctl`, and `sudo`: systemd inspection/logging and the existing privileged service/timer actions or package update command.
- `python3`: `serve` HTTP server.

Other functions use standard Ubuntu command-line tools such as `find`, `ps`, `ip`, and `df`.

## Checks

Syntax-check every shell file with:

```bash
find . -type f -name '*.sh' -print0 | xargs -0 -n1 bash -n
```

Load the library in a fresh interactive shell with `bash --noprofile --norc -ic 'source ./src/load.sh; daily_help'`. Interactive selection and destructive system operations should be tested only with safe local fixtures; do not test systemd stop/disable/restart operations against live units.
