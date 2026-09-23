# textimer

Bash timer that reads a sequence of countdowns from a text file, playing a
sound at the start of each one.

## Usage

Each file is its own timer. Run one by name with `--NAME` (looks for a file
called `NAME` next to `timer.sh`):

```sh
./timer.sh --kegel         # runs ./kegel (also the default with no args)
./timer.sh ./some/path     # a plain path also works
PLAYER=ffplay ./timer.sh --kegel   # use ffplay instead of mpv
SOUND_DIR=./sounds ./timer.sh --kegel
```

Sounds are looked up as `SOUND_DIR/<n>.mp3` (default `SOUND_DIR` is the
script's own directory, where `1.mp3`..`6.mp3` already live).

## File format

One entry per line:

```
SECONDS[-SOUND][xREPEAT]
```

- `SECONDS` — countdown length in seconds (`0` just plays the sound with no wait)
- `SOUND` — which `<n>.mp3` to play at the start; default `1`
- `REPEAT` — how many times to repeat this exact entry; default `1`

Blank lines and lines starting with `#` are ignored.

Examples:

| line       | meaning                                      |
|------------|-----------------------------------------------|
| `2`        | 2s, sound 1, once                              |
| `30-2`     | 30s, sound 2, once                             |
| `2x60`     | 2s, sound 1, repeated 60 times                 |
| `2-2x60`   | 2s, sound 2, repeated 60 times                 |
| `2,5x30`   | 2s then 5s (sound 1 each), alternating, 30 times each |
| `2-2,5-3x30` | 2s(sound 2) then 5s(sound 3), alternating, 30 times each |

See `example_3sets` for a 3-set file worked from that spec.
