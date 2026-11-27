# Chirp (Godot)

You are a smoke detector with a dying battery. Chirp at 3 a.m. without getting found.

## Play in your browser

https://feetball.github.io/chirp/

The web version is the same game, exported from this project into `docs/`. Browsers use Godot's simpler Compatibility renderer, so it has no global illumination or light haze; the desktop build looks better. The first load is about 40 MB.

## Run

Needs Godot 4.7 or newer (standard build, Forward+ renderer).

- Open this folder in the Godot editor and press F5, or
- `godot --path .` from this folder.

## Controls

- Click a detector to choose your spot at the start of each night.
- Space, the CHIRP button, or clicking yourself: chirp.
- Click another detector: throw a chirp there (2 battery).
- 1: False Alarm (once a night, 5 battery). 2: Hold Breath. 3: Voice Decoy (3 battery).

## Modes and features

- Story mode: five chapters across one house's year, each a short week with a score goal. Progress is saved.
- Free play: any house, with a different homeowner each week (Dave, Priya, Grandpa Walt, Jess).
- Unlockable detectors, earned from lifetime score: CO alarm (3,000), vintage detector (10,000), smart speaker (25,000 or finish the story).
- Getting caught plays out: the homeowner yanks your battery, falls off the stool, and you end up in the junk drawer.
- Close-up camera on big moments (can be turned off in the bottom bar).
- Instant replay: the best moment of each night can be watched again from the end-of-night card. Watching it saves a snapshot PNG to Pictures/Chirp.

## Sound

Recorded sounds are CC0 recordings from Freesound, listed in `CREDITS.md`. If a file is missing, the game falls back to synthesised sound.

## Files

- `main.gd`: rules, homeowner and pet behaviour, the 3D house, lighting and interface.
- `houses.gd`: the three floor plans, detector spots and furniture lists.
- `models.gd`: furniture, homeowner and pet models, built in code.
- `sfx.gd`: sound: recorded files from `sounds/`, with synthesised fallbacks.
- `docs/`: the web export served by GitHub Pages (rebuild with `godot --headless --export-release "Web" docs/index.html`).

## Test hooks

- `godot --headless --path . -- --sim --runs=5` plays scripted bots through full weeks and prints scores.
- `godot --path . -- --shot=name --house=0 --state=walk` saves a screenshot to the user data folder and quits.
  States: `title`, `story`, `pick`, `walk`, `inspect`, `alarm`, `caught`, `drawer`.
- `godot --headless --path . -- --selftest` runs story, capture, replay and unlock checks and prints SELFTEST OK.
