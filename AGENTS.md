# AGENTS.md

Godot 4 (GDScript) idle game: spin a slot machine for money/spins/fish, then raid procedurally
generated "ghost tanks" to steal fish. Single 512x256 viewport, GL Compatibility renderer,
Jolt physics. Source, comments, test names, and all player-facing text are Vietnamese.

## Commands

Godot is not on `PATH` on every machine. The project was last opened with `/home/test/Apps/Godot`
(recorded in `.godot/editor/project_metadata.cfg`); substitute your own binary if it differs.

```bash
# Run the game (main scene is res://code/game.tscn, referenced by uid)
godot --path .

# Run all GUT tests (GUT 9.7.1 is vendored in addons/gut); last verified on Godot 4.8.beta2
# -> 83 tests, all passing, ~7s
godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit
```

`.gutconfig.json` already sets `dirs: ["res://test/"]`, `include_subdirs`, `should_exit`, so a bare
CLI run is enough. Useful GUT flags for narrowing:

```bash
-gselect=man_tron            # only test scripts whose filename contains this
-gtest=res://test/test_game.gd
-gunit_test_name=luu          # only test functions whose name contains this
```

Tests are real-time in places (`wait_seconds(GameConfig.SAVE_DELAY + 0.5)`, `wait_frames`), so the
suite takes seconds, not milliseconds. The runner prints one `[DEPRECATED] wait_frames` notice per
call (60+) at this GUT version; that noise is expected and not a failure. There is no separate
lint/format step; the only style config is `.editorconfig` (UTF-8) and `.gitattributes` (LF).

## Layout

| Path | Role |
| --- | --- |
| `code/game.gd` + `code/game.tscn` | Root scene. Owns `UserData`, fish nodes, autosave, opens the steal screen. Group `Game`. |
| `code/fish_tank.tscn` | Tank visuals, static `Bounds` walls, and the `Fishes` Node2D (group `Fishes`). |
| `code/fish/` | `Fish` (CharacterBody2D that drifts and bounces) + its scene. |
| `code/slot_machine.*`, `code/rare_slot_machine.*` | The two slot machines; both read/write `Game.money`/`spins`. |
| `code/data/` | Pure `RefCounted` model + serialization + config. No nodes, no UI. |
| `code/ui/` | Reusable UI pieces: `StatPill` (icon + number pill) built from `stat_pill.tscn`. |
| `code/steal/` | Steal minigame: rules (`steal_session.gd`), result (`steal_result.gd`), UI (`steal_screen.gd`), standalone demo scene. |
| `test/` | GUT suites, one per subject, Vietnamese function names. |
| `addons/gut/` | Vendored test framework. Do not edit. |

## Architecture

Three layers, kept strictly apart:

1. **Model** (`code/data/`): `UserData` -> `TankData` -> `FishData`/`DecorData`. All are
   `RefCounted` with a static `create(...)` factory (no constructor args), `to_dict()` /
   `static from_dict()`, and `class_name` globals so no preloads are needed. `species_id` is a key
   into `SpeciesDb.SPECIES`; rarity and texture live on the species, never on the fish.
2. **Rules** (`GhostTankGenerator`, `StealSession`, `StealResult`): mutate model objects and return
   results. They never touch the scene tree.
3. **Presentation** (`Game`, `StealScreen`, slot machines, `Fish`): scene nodes. `StealScreen` builds
   its whole UI in code from the model and exposes `fish_nodes` / `decor_nodes` / `lock_labels` /
   `spin_button` arrays so tests can assert layout and content.

Data flow for a raid: `Game.open_steal()` -> `StealSession.start(user)` -> `GhostTankGenerator.generate(level, seed)`
-> `StealScreen.create(session)` -> user presses spin -> `StealSession.attack()` moves fish into
`user.tank` (new ids) and out of the ghost tank -> `StealScreen` emits `attack_done` -> `Game`
respawns positions, refreshes labels, marks dirty. Closing the screen triggers `_sync_fish_nodes()` and
an immediate `save_now()`.

The model is the source of truth for the player tank. `Game._sync_fish_nodes()` diffs
`user.tank.fishes` against `_fish_nodes` (id -> node) on every change: missing nodes are instantiated,
orphaned nodes are freed. `game.tscn` contains one placeholder `Fish` under `Fishes` that `_ready()`
deletes on startup (a test asserts it does not get duplicated) - never add fish by hand to the scene.

## Conventions

- Config numbers live in `code/data/game_config.gd`, `ghost_config.gd`, `code/steal/steal_config.gd`
  as `const`. Do not hardcode balances in logic; add or adjust values there.
- Comments frequently mark placeholders as `TẠM` (temporary) and name the teammate who owns the real
  version (Phát, Tai, Trung) plus the integration step ("phần 5"). When replacing placeholder content,
  keep that convention rather than silently deleting the marker.
- Naming: files `snake_case.gd`, one `class_name` per file in `PascalCase`, tests `test_<chủ_đề>.gd`
  with `test_<cụm tiếng Việt>()` functions, signals in past tense (`back_pressed`, `attack_done`).
- Mutate player stats through `Game.money` / `Game.spins` / `Game.attacks`. Those setters refresh
  labels and schedule the save. Writing `game.user.money` directly skips both. `StealSession` is the
  sanctioned exception: it debits `user.attacks` and `Game` refreshes/saves when the result comes back.
- Timing/randomness is injected, not global: `GhostTankGenerator.generate(level, seed)` is
  deterministic for a given level+seed (only ids differ), `StealSession.start(user, seed)` and
  `StealSession.forced_roll` exist for tests. Reuse these hooks instead of stubbing `randf`.
- Godot group lookups (`get_tree().get_first_node_in_group("Game"/"Fishes")`) are how slot machines and
  fish find their context. Groups are declared in `[global_group]` in `project.godot`; keep node names
  and groups stable (`Game`, `SlotMachine`, `RareSlotMachineButton`, `RareSlotMachine`, `StealButton`,
  `MoneyPill`, `SpinsPill`, `AttacksPill`, `MessageLabel` are all addressed by path in code/tests).
- HUD numbers live in `StatPill` nodes (`code/ui/stat_pill.tscn`), not labels: set them with
  `pill.set_value(n)` and style every pill through the one shared `StyleBoxFlat` in that scene.
  `Game.refresh_labels()` is the only place that pushes player stats into them.
- `.gd.uid` files are committed alongside scripts. They are generated by the editor; let it
  regenerate them rather than hand-writing uids when adding or renaming files.

## Testing

- `extends GutTest`, then `add_child_autofree(...)` / `free()` and `await wait_frames(n)` when the
  scene needs `_ready` or layout to settle (layout-dependent assertions need ~3 frames).
- Any test that touches persistence must point at a temp path and clean up both the file **and** its
  `.bak`: `g.save_path = "user://test_game_save.json"` before `add_child`, and delete in
  `before_each`/`after_each`. Never let a test write `user://save.json`.
- Screen tests drive signals directly (`scr.spin_button.pressed.emit()`) instead of simulating input,
  and read `session.forced_roll` / `session.ghost` to make outcomes certain.
- `test_bo_cuc.gd` asserts no visible Label/Button/CheckBox rectangles intersect (except the `KHÓA`
  marker) and that long messages stay on screen. Adding controls to the steal screen means updating
  that layout, and long Vietnamese strings must still fit 512x256.
- `test_font.gd` walks the shared font (project setting `gui/theme/custom_font`, VT323) and asserts
  every Vietnamese diacritic plus a hardcoded list of UI strings renders. If you add user-facing text,
  the glyphs must exist in that font and the string should be added to that list, otherwise the web
  build shows tofu boxes.
- Logic tests (no nodes) are preferred: build a `UserData` by hand, call `StealSession.attack()`, assert
  on `StealResult`. Fish used in these tests are appended directly to `tank.fishes`, bypassing scenes.

## Gotchas

- Saving is debounced (`GameConfig.SAVE_DELAY`, 1.0s) because a browser tab can close without notice;
  `Game._notification(NOTIFICATION_WM_CLOSE_REQUEST)` flushes when dirty. Anything that changes player
  state must call `_mark_dirty()` (or a setter that does) or the change can be lost.
- `SaveStore.load_user()` returns `null` for missing, corrupt, or version-mismatched files. `Game`
  responds with `SaveStore.backup_unreadable()`, which renames the bad file to `<path>.bak` (deleting
  any previous `.bak`) so the next save cannot destroy evidence. Bump `UserData.SAVE_VERSION` when the
  schema changes; old saves will be backed up rather than migrated.
- `IdUtil.new_id(prefix)` is time+counter+random, not a UUID, and the counter is per-process; it is
  unique within a run (`test_du_lieu.gd` checks 1000 ids), which is all the game needs.
- Thieving always copies fish with `duplicate_with_new_id()`: the stolen fish keeps species/size/plain
  but gets a fresh id in the player's tank, and the original is removed from the ghost tank. Never
  move the same `FishData` instance between tanks.
- A ghost tank always locks its rarest non-plain fish (`locked_fish_id`); locked fish are excluded from
  `stealable_fish()` and shown with a `KHÓA` label. Plain fish slip back into the tank unless `use_clamp`
  is on, and with the clamp at most `StealConfig.CLAMP_MAX_STOLEN` fish are kept per spin. An attack
  that fails on turns or on an empty pool must not spend a turn.
- Every fish in the ghost tank shares one shadow texture (`StealSession.SHADOW_TEXTURE`, deliberately
  `fish.png`, not the per-species art) so rarity cannot be read from the silhouette. A test enforces
  this.
- `StealScreen` is created only through `StealScreen.create(session)` (it sets `session` before
  `_ready`); `Game.open_steal()` guards against opening a second one.
- `rare_slot_machine.gd` hides itself on any mouse click via `_gui_input` and hides its launch button
  after spinning, so it is a one-shot reward, unlike the main slot machine.
- `slot_machine.gd::_check_result()` contains a leftover `print(game.money, " ", game.spins)`; harmless
  but noisy under the test runner.
- Node/scene tests load scenes by path (`res://code/game.tscn`, `res://code/steal/steal_demo.tscn`);
  `steal_demo.tscn` has no uid and exists purely to run the steal screen alone with F6.
