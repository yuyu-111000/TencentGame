# TencentGame2026

Godot project for *Nameless Town*, a first-person fixed-view narrative puzzle
game. The player explores by clicking scene hotspots, switching compositions,
inspecting objects, and observing how unreliable memories alter the same space.

## Fixed technical baseline

- Godot **4.6.3 Standard** with GDScript
- Windows x86_64 as the first review build
- 1280 × 720 logical viewport with aspect ratio preserved
- Compatibility renderer for broad review-machine support
- No third-party runtime or test dependencies yet

The team should use the same Godot patch version. Godot `.uid` files and future
`export_presets.cfg` files belong in version control.

## Open the project

A portable editor is prepared locally under the ignored `.tools/` directory:

```powershell
& .\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe --editor --path .
```

Other team members can download the same Standard build from the
[official Godot 4.6.3 archive](https://godotengine.org/download/archive/4.6.3-stable/).

## Verify the project

```powershell
& .\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe `
  --headless --path . --editor --quit

& .\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe `
  --headless --path . --script res://tests/test_runner.gd
```

The first command imports and parses the project. The second runs the dependency-
free state, save, validation, and main-scene smoke tests.

## Current and planned structure

```text
game/
  core/         Story event orchestration and fixed-view routing
  interaction/  Scene-view data and clickable hotspots
  main/         Apartment first-person greybox
  state/        Cross-scene story state and versioned save service
tests/        Headless tests that return a non-zero process code on failure
docs/         Product constraints, competition checklist, and rights tracking
builds/       Planned, ignored local export directory
```

State identifiers use lowercase dotted namespaces:

```text
quest.old_photo.completed
memory.childhood.photo_unlocked
puzzle.study_clock.solved
```

Do not put runtime progress into dialogue resources or individual scene scripts.
`GameState` is the current source of truth for small cross-scene facts.

## Current playable greybox

The apartment greybox now supports:

- fixed first-person views for the bedroom, hallway, kitchen, and mirror;
- dynamically generated hotspots for navigation and narrative events;
- notebook, medal, radio, sleep, and mirror-awakening state changes;
- save/load restoration of the current view and narrative state.

The next vertical-slice boundary is to replace text compositions with layered
placeholder art, add transitions and inspection overlays, and implement the
notebook UI. A general quest editor, free-form inventory, or universal puzzle
framework should still wait for a second real use case.
