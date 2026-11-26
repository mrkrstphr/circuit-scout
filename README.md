# Circuit Scout

A small, complete, Android-first tile puzzler inspired by the deliberate
collect-and-escape feel of classic games such as Chip's Challenge. Original
branding, original levels, and original reusable pixel art.

**Godot 4.5.1 · GDScript · GL Compatibility · no plugins**

![Gameplay](docs/gameplay.png)

**Play in your browser:** [Circuit Scout](https://mrkrstphr.github.io/circuit-scout/) (works on
phones with touch; nothing to install). The web build is exported with the
`Web` preset to `build/web/` and published on the `gh-pages` branch.

## Play in the editor

1. Install the standard (non-.NET) [Godot editor](https://godotengine.org/download/).
   This project was tested with **4.5.1**.
2. Import `project.godot`.
3. Press **F6** with `main.tscn` open, or **F5** to run the project.

Or, with Godot on your PATH:

```sh
godot --path /absolute/path/to/circuit-scout --editor
godot --path /absolute/path/to/circuit-scout
```

## What's included

- Thirty-six hand-built, solvable sectors across six themed areas.
- Collect every circuit, then find the exit portal.
- Three colors of single-use keys and matching labeled doors.
- Pushable crates that turn water into bridges.
- Water boots, heat boots, ice, turning conveyors, and turn-based patrolling sentries.
- Two independent switch banks with normal/inverse gates and return-trip puzzles.
- One-tile swipes and a large tap/hold D-pad. No precision tile tapping required.
- Undo, restart confirmation, pause, level hints, a field guide, and a level picker.
- Local progression, best step counts, sound settings, and reduced motion.
- Original 16px pixel-art sprites, synthesized sound effects, and Android launcher art.
- An Android export preset for ARMv7 and ARM64, with no network permissions.
- No ads, accounts, analytics, downloads, or runtime services.

This is a polished starter campaign, not a feature-complete recreation of Chip's
Challenge. It deliberately omits its proprietary art, characters, and levels,
as well as advanced mechanics such as teleporters and cloning machines.

## Campaign progression

Each mechanic gets a focused run of practice before the next arrives. Later
sectors revisit familiar tools in combinations rather than adding new rules.

| Sectors | Focus |
|---|---|
| 1–3 | Movement, collecting circuits, planning a return route |
| 4–7 | Single-use red keys, returning to doors, blue keys, key chains |
| 8–11 | Pushing crates, lining up bridges, two banks, deep channels |
| 12–14 | Water boots, repeat crossings, bridging to equipment |
| 15–17 | Ice, wall stops, approaching from another direction |
| 18–20 | Conveyors, return routes, ice/conveyor combinations |
| 21–23 | Heat boots, repeat crossings, matching both boots to hazards |
| 24–26 | Sentry timing, passing places, delivering crates near patrols |
| 27–30 | Combined expeditions, three-color locks, equipment chains, final patrol |
| 31–32 | Bank A, normal/inverse gates, remote switches, reopening a return route |
| 33–34 | Independent bank B, coordinating both banks across multiple rooms |
| 35–36 | Six-room relay marathon, repeated bank changes, key-operated return shortcut |

The relay chapter starts gently, then requires repeated trips between switch
rooms. Sector 35 needs at least five A toggles and three B toggles; sector 36
needs at least three A toggles and two B toggles. Exhaustive capped searches
guard those requirements, not just solvability. A completed 30-sector save
automatically unlocks sector 31, retaining all scores and settings.

The original ten maps remain in the campaign. Existing saves automatically
move scores and the current sector to their new positions, retaining settings
and access to previously reached content. Inserted practice sectors remain
available to revisit, but are not falsely marked complete.

## Controls

| Action | Touch | Desktop |
|---|---|---|
| One step | Swipe on board or tap D-pad | Arrow keys / WASD |
| Walk | Hold a D-pad direction | Hold a movement key |
| Undo | Undo button | Z |
| Restart | Restart button, then confirm | R |
| Hint | ? button | H |
| Pause | II button / Android Back | Escape |

Sentries advance once per successful tile movement, including forced movement.
Blocked moves do not advance the world. You cannot pass through a sentry even
if it would move away on that turn. Slides and conveyor chains are one undoable
manual action. Up to 200 actions are remembered within a level.

Progress saves when a sector is completed. In the browser it is kept in the
site's local storage (IndexedDB), so it survives reloads but not clearing site data. Closing the app mid-sector restarts
that sector next time; it does not restore an unfinished board or undo history.
Pausing/backgrounding the running app preserves the board.

## Android

See **[Android build instructions](docs/ANDROID.md)** for SDK requirements,
export, signing, installation, and the remaining device checks.

A **debug-signed test APK** has now been built at `build/circuit-scout.apk`
(also delivered separately as `../circuit-scout.apk`). It supports Android 7.0+
on ARMv7/ARM64 phones. Its signatures, package contents, lack of requested
permissions, and 16 KB library alignment have been checked.

On your Android phone, download the APK, open it from Downloads, and follow
Android's installation prompts. If needed, allow "Install unknown apps" for the
browser or Files app you used; you can turn that permission off afterward.
The source ZIP excludes build artifacts, so download the APK separately.

The game and UI were tested on Linux in the actual Godot runtime. Android
installation, device behavior, and store readiness remain unverified.

## Tests

Requires Python 3 and the Godot editor binary. Linux rendered UI tests also
require Xvfb (`xvfb-run`).

```sh
python3 tools/check.py --godot /absolute/path/to/godot --ui
```

Without a display, run rules and the campaign solver only:

```sh
python3 tools/check.py --godot /absolute/path/to/godot
```

- Rules tests assert keys, doors, hazards, both kinds of boots, patrol collisions,
  crates, ice, conveyors, independent switch banks, inverse gates, and undo behavior.
- A breadth-first search solves all thirty-six levels, writing routes to
  `tests/solutions.json`. Those routes minimize manual actions, not necessarily
  the displayed tile-step score.
- Rendered integration tests instantiate `main.tscn`, inject real mouse, key,
  and screen-touch events, exercise controls and recovery, replay the whole
  campaign, reload saved progress, and inspect layouts at 360×640, 412×915,
  480×900, and 768×1024.
- The smallest tested window renders the direction pad at least 48×48 pixels
  per direction. This is a desktop layout check, not an Android density/device test.
- UI tests refresh screenshots under `docs/` and temporarily back up/restore
  an existing game save. Do not run them concurrently with the game.
- The checker fails on script/runtime errors even if Godot exits with code zero.
- Tests guard mechanic introduction order and migration of all legacy resume
  points, including a real old-save load, Continue, save, and reload.

## Project layout

```text
project.godot             Engine configuration
main.tscn                Main scene
scripts/puzzle.gd        Pure deterministic rules and undo snapshots
scripts/main.gd          UI, touch/keyboard input, audio, progression, settings
scripts/board.gd         Nearest-filtered tile renderer and movement tween
levels/campaign.json     Thirty-six original level maps and hints
assets/                  Original CC0 art
tools/make_art.py        Rebuild the tile atlas without dependencies
tools/check.py           Import, rules, solver, and optional rendered UI checks
tests/                   Rules, UI tests, and generated solution routes
export_presets.cfg       Android APK and browser export configuration
```

To add a level, append a rectangular map with one `@` and one `E` to the
campaign JSON. Sector counts in the UI follow the campaign length. Update the
campaign count and introduction-order assertions in the tests when expanding it.
Keep the legacy save mapping stable if reordering levels. Run the tests after
any map change.

| Symbol | Tile |
|---|---|
| `#` / `.` / `@` | Wall / floor / player start |
| `*` / `E` / `C` | Circuit / exit / pushable crate |
| `r b g` / `R B G` | Colored keys / matching doors |
| `~` / `!` | Water / embers |
| `w` / `f` | Water boots / heat boots |
| `i` | Straight-line ice |
| `> < ^ v` | Directional conveyors |
| `M` | Horizontal patrolling sentry |
| `a` / `s` | Bank A / B toggle switches (labeled A / B in game) |
| `X` / `x` | Bank A gates, open when ON / OFF (labeled A+ / A-) |
| `Y` / `y` | Bank B gates, open when ON / OFF (labeled B+ / B-) |

Crates can move onto bare floor or water only. They cannot cover circuits,
keys, doors, portals, ice, conveyors, equipment, switches, gates, or sentries.
Both banks start OFF. Only entering a switch toggles its bank, including forced
entry from ice or conveyors; stepping off does not. All switches for a bank
control the same gates. Sentries cross open gates but cannot operate switches.
Gate changes do not crush an occupying sentry; it may leave a closed gate.
Undo restores bank state along with the rest of the board.

## Licensing

Code and level data: **MIT**, see [LICENSE](LICENSE).
Art: **CC0 1.0**, see [asset provenance](assets/LICENSE.md).
All are free to modify and redistribute, including commercially.
Godot and its bundled components have their own
[license notices](https://godotengine.org/license).

This project is not affiliated with or endorsed by the owners or creators of
Chip's Challenge.
