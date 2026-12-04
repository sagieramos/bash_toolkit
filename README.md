# Bash Toolkit

A collection of Bash functions for navigating files and Git repositories, searching history, managing system services, and running common system tasks.

The toolkit works as a purpose-based library: modules are sourced from `src/load.sh`, and public commands are registered in `src/lib/core.sh` for `bhelp` and `fhub`.

## Features

- Interactive file, directory, media, and text search
- Git status, log, and branch helpers
- Process, listening-port, service, timer, cron, journal, and package management
- HTTP serving and clipboard support
- An interactive function launcher and command help registry
- Optional integration with `fzf`, `eza`, `ripgrep`, `bat`, and common desktop tools

## Project layout

```text
bash_toolkit/
├── install.sh
├── load.sh
├── README.md
└── src
    ├── files
    │   ├── archive.sh
    │   ├── finder.sh
    │   └── media.sh
    ├── git
    │   └── git.sh
    ├── help
    │   └── bhelp.sh
    ├── lib
    │   ├── core.sh
    │   └── systemd.sh
    ├── load.sh
    ├── shell
    │   ├── fhub.sh
    │   ├── history.sh
    │   ├── navigation.sh
    │   └── network.sh
    └── system
        ├── cron.sh
        ├── dashboard.sh
        ├── monitor.sh
        ├── packages.sh
        ├── ports.sh
        ├── processes.sh
        └── systemd.sh
```

## Installation

Run the installer from the project directory:

```bash
./install.sh
```

The default installation destination is `~/.bash_functions`. The installer:

- Stages and activates the toolkit
- Creates `~/.bash_functions/load.sh` for backward-compatible loading
- Adds one loader line to `~/.bashrc` if it is missing
- Creates a timestamped backup before replacing an existing installation

Start a new terminal or reload Bash:

```bash
source ~/.bashrc
```

To install in another location:

```bash
./install.sh --prefix "$HOME/path/to/bash-functions"
source "$HOME/path/to/bash-functions/src/load.sh"
```

Custom installations are not added automatically to `~/.bashrc`.

### Manual loading

Load the library without installing it:

```bash
source /absolute/path/to/bash_toolkit/src/load.sh
```

Re-sourcing the loader is safe. In interactive Bash, `fh` is bound to `Ctrl-X`, then `Ctrl-R`.

### Uninstallation

Remove the default installation and its managed `.bashrc` loader line:

```bash
./install.sh --uninstall
```

For a custom location:

```bash
./install.sh --prefix "$HOME/path/to/bash-functions" --uninstall
```

## Quick start

```bash
bhelp       # List public functions and descriptions
fhub        # Interactive function launcher
fh          # Search command history with fzf
fcd         # Find a directory and cd into it
ftext PATTERN [DIRECTORY]
```

Every public function accepts `-h` or `--help` where supported.

## Command reference

### Help and navigation

| Command | Description |
| --- | --- |
| `bhelp` | List public functions and their descriptions. |
| `fhub [QUERY]` | Open the interactive function launcher. Supports `--list`. |
| `fh [QUERY...]` | Search Bash history with `fzf` and place the selection on the command line. |
| `mkcd DIRECTORY` | Create a directory and enter it. |
| `croot` | Change to the root of the current Git repository. |
| `ll [PATH...]` | List files with `eza` when available, otherwise `ls`. |

### Files and media

| Command | Description |
| --- | --- |
| `fcd [START_DIR]` | Find a directory with `fzf` and change into it. |
| `fopen [DIRECTORY]` | Find a file and open it with the desktop default application. |
| `fedit [DIRECTORY]` | Find a file and open it in `$EDITOR` (or `nano`). |
| `fcopy [SEARCH_DIR]` | Find a file and copy its path to the clipboard. |
| `ftext PATTERN [DIRECTORY]` | Search file contents with ripgrep and preview matches. |
| `fmpv [DIRECTORY]` | Find media and play it with `mpv`. |
| `extract ARCHIVE` | Extract tar, zip, 7z, rar, gzip, or bzip2 archives. |
| `backup FILE_OR_DIRECTORY` | Create a timestamped `.bak` copy. |

### Git

| Command | Description |
| --- | --- |
| `gs` | Show short Git status. |
| `glog` | Show the latest 20 commits as a decorated graph. |
| `gco` | Interactively select a local branch and switch to it. |

### Network and system

| Command | Description |
| --- | --- |
| `serve [OPTIONS] [PORT] [DIRECTORY]` | Start a lightweight HTTP server with Python. |
| `fport [PORT]` | Inspect listening ports and terminate selected processes. |
| `fkill` | Select a process and send it `SIGTERM`. |
| `fjournal` | Select a systemd unit and journal priority, then browse logs. |
| `fservice [ACTION]` | Manage services: `list`, `status`, `start`, `stop`, `restart`, `enable`, `disable`, `journal`, or `unit`. |
| `ftimer [ACTION]` | Manage timers: `list`, `status`, `start`, `stop`, `restart`, `enable`, `disable`, `journal`, or `unit`. |
| `fcron [ACTION]` | Manage the user's crontab: `list`, `add`, `edit`, `remove`, or `logs`. |
| `update` | Run `apt update`, `apt upgrade`, and `apt autoremove`. |

## Optional dependencies

Install only the tools needed for the functions you use:

- `fzf`: interactive file, history, process, Git branch, launcher, journal, and systemd selection
- `rg` (ripgrep): content search in `ftext`
- `bat` or `batcat`: highlighted `ftext` previews; `sed` is used as a fallback
- `mpv`: media playback
- `eza`: enhanced `ll` output; `ls` is the fallback
- `xdg-open`: desktop file launch
- `wl-copy`, `xclip`, or `xsel`: clipboard support
- `unzip`, `7z`, or `unrar`: archive extraction for those formats
- `systemctl`, `journalctl`, and `sudo`: systemd operations
- `python3`: the `serve` HTTP server
- `crontab`: cron job management
- `apt`: package updates

Standard Unix tools such as `find`, `ps`, `ip`, `df`, `tar`, `gunzip`, and `bunzip2` are also used.

## Environment variables

- `BASH_FUNCTIONS_COLOR=0`: disable ANSI colours
- `NO_COLOR`: disable ANSI colours
- `EDITOR`: choose the editor used by `fedit`

## Checks

Syntax-check every shell file:

```bash
find . -type f -name '*.sh' -print0 | xargs -0 -n1 bash -n
```

Load the library in a fresh interactive shell:

```bash
bash --noprofile --norc -ic 'source ./src/load.sh; bhelp'
```

Interactive selection and destructive operations should be tested only in safe environments. Do not test service stop, disable, or restart actions against live units without intending to change them.
