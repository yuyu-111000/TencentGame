# TencentGame2026

Preparation project for a small-team 2D narrative puzzle game: the protagonist
has lost their memories and gradually reconstructs them through tasks,
exploration, and puzzles.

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
  main/       Stable room/UI shell and preparation screen
  state/      Cross-scene story state and versioned save service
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

## Next implementation boundary

The next vertical-slice work should add one room, basic player movement, one
interactable object, and one short dialogue. A general quest editor, inventory,
branching expression language, or reusable puzzle framework should wait until a
second real use case proves it is needed.
