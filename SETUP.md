# textimer — setup & portability

A bash timer that reads countdown sequences from a text file and plays an
mp3 cue at the start of each one. Built for interval-style routines (the
included `kegel` file is one example). Can be run from a terminal, or
toggled on/off with a Hyprland hotkey with no terminal involved at all — see
[`README.md`](README.md) for the file format and CLI usage.

## What's in this directory

| File | Purpose |
|------|---------|
| `timer.sh` | Runs one timer file start to finish, playing sounds and counting down |
| `timer-toggle.sh` | Hotkey-friendly wrapper: starts the timer detached (no terminal), or stops it if already running |
| `kegel` | Your actual timer file — edit this to change the routine |
| `example_3sets` | A worked example of the 3-set / alternating-pair syntax |
| `1.mp3` … `6.mp3` | Sound cues, referenced by number from timer files |
| `README.md` | File format reference and CLI usage |

Nothing here is hardcoded to a specific run: `timer.sh` and `timer-toggle.sh`
both resolve their own directory at runtime (`dirname "${BASH_SOURCE[0]}"`),
so the whole folder is self-contained and works from wherever it's placed.

## Requirements

All of these ship in a stock Omarchy install (`omarchy-base.packages`), so a
fresh Omarchy machine needs nothing extra:

- `bash`
- `mpv` (the default `PLAYER`; `ffplay` also works via `PLAYER=ffplay`)
- `notify-send` (libnotify) — desktop notifications on start/stop/finish;
  served by Omarchy's built-in shell, no separate notification daemon needed

## Hotkey setup (SUPER + SHIFT + K)

Already wired up in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + K", "Kegel timer toggle", os.getenv("HOME") .. "/Projects/textimer/timer-toggle.sh --kegel")
```

`os.getenv("HOME")` is resolved by Hyprland at config-load time, so this
binding follows whatever account it's running under — no username-specific
path baked in.

- 1st press — starts `./kegel` in the background, notifies "Started kegel"
- 2nd press (while running) — stops it immediately, notifies "Stopped kegel"
- Left alone — finishes on its own, notifies "finished", cleans up after itself

To point it at a different timer file, change `--kegel` to `--<name>` for any
file living next to `timer.sh`. After editing `bindings.lua`, run
`hyprctl reload` then `hyprctl configerrors` to confirm it's clean.

State while running lives in `/run/user/$UID/textimer-<name>.pid` — this is
ephemeral per-login-session runtime storage, recreated automatically. Nothing
here needs backing up or copying.

## Moving to a new machine

Checklist — assumes the project goes back to the same path relative to
`$HOME` (`~/Projects/textimer`); the username itself can differ, since the
hotkey line resolves `$HOME` dynamically:

1. **Copy this whole directory** (`~/Projects/textimer/`) to the new
   machine, same path. That's `timer.sh`, `timer-toggle.sh`, `kegel`,
   `example_3sets`, `1.mp3`–`6.mp3`, and these `.md` files. Nothing in here
   needs adjusting — the scripts are location-independent.
2. **Copy the one binding line** into the new machine's
   `~/.config/hypr/bindings.lua` (shown above under Hotkey setup). If that
   file already has other custom bindings, just add the line — don't
   overwrite the file.
3. **Nothing else** — `mpv`, `bash`, and notification support are already
   part of any stock Omarchy install, so there's no separate package install
   step.
4. After copying, `hyprctl reload && hyprctl configerrors` to confirm the
   binding loaded with no errors, then test with the actual hotkey.

If you ever put the project somewhere other than `~/Projects/textimer`,
update the path in that one `bindings.lua` line to match — that's the only
place a path is hardcoded anywhere in this setup (and even that one is
relative to `$HOME`, not a specific username).

### Making this automatic instead of manual

This directory isn't under `~/.config`, so it's outside the usual
dotfiles-backup scope — it won't travel with a `~/.config` backup/sync setup
on its own. Two straightforward ways to make it automatic instead of a
manual copy step:
- Put `~/Projects/textimer` itself under version control (its own git repo,
  or folded into a dotfiles repo) and clone it on the new machine.
- If already syncing other config/notes between machines (e.g. via
  Syncthing), add this folder to that sync too.

Either way, the `bindings.lua` line still needs to exist on each machine,
since Hyprland config isn't part of this project's own directory.
