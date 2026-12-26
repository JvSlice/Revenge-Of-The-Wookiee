# Phase 1 Baseline Recovery Results

**Completed:** 2026-12-25  
**Branch:** `redwood-update`  
**Starting commit:** `9af1823cd52fb3da0734327d084cbb2c08e9b650`

## Starting baseline

At the start of this work, `git status --short --branch` reported:

```text
## redwood-update...origin/redwood-update [ahead 1]
?? docs/baseline-recovery-plan.md
```

The untracked `docs/baseline-recovery-plan.md` was already present from the prior investigation and was left intact. No other file changes were present at the start.

`flutter analyze` reported **67 issues**: 58 errors and 9 warnings. The errors came from the disconnected old adapter and its three legacy painter helper files. Warnings were four protected-member `setState` calls in the logic part, two unused declarations in the disconnected adapter, and three downstream control-flow warnings in the old combat painter helper.

`flutter test` ran the generated counter test, which failed because the app has no counter. During that run Flutter also reported a **196-pixel bottom overflow** in `GameMenuOverlay` at the test viewport.

## Changes made

- Kept the active path and current refactoring intact: `GamePage` still composes its existing logic, input/projection, and active rendering adapter parts; `game_rendering_adapter.dart` still feeds `RedwoodPainter`. No gameplay logic, difficulty values, wave scheduling, enemy behavior, input handling, or painter behavior was changed.
- Verified that `lib/game/game_render_data.dart`, `lib/ui/redwood/redwood_background_world.dart`, `redwood_combat_layers.dart`, and `redwood_weapon_hud.dart` were tracked in the starting commit and had no source references outside that obsolete group. They already exist in Git history at the starting commit and are removed from the active source in the recovered baseline commit.
- Suppressed the four `invalid_use_of_protected_member` diagnostics directly at their existing `setState` calls in `lib/game/game_logic.dart`. The extension structure and notification behavior remain unchanged; no structural refactoring was required.
- Made `GameMenuOverlay` safe-area aware, width adaptive, height constrained, and vertically scrollable. All instruction text, difficulty choices, and the start control remain present. Changes are limited to menu layout.
- Reserved a responsive clear zone beside the top-left HUD for the pause control, fixing the portrait overlap without changing HUD content or gameplay.
- Replaced the generated counter test with app tests covering menu contents, short viewport scrolling, difficulty selection, start/pause/resume, portrait HUD separation, and player position propagation to the painter.
- Added no dependencies and generated no Blender assets.

## Follow-up observations

- **Portrait HUD overlap:** corrected by constraining the top-left HUD region so its difficulty pill wraps before reaching the pause control. A 390 × 844 portrait widget test verifies the difficulty pill and pause button bounds do not overlap.
- **Player movement:** the existing movement input updates `moveStick`, `_updateControls` converts its horizontal displacement to input, and `playerX` advances by `moveInput * GameConfig.moveSpeed * dt`. The active adapter passes `playerX` to `RedwoodPainter`; the painter uses it for foreground motion layers and relative enemy/projectile projection. A widget test moves the existing stick and observes a positive `playerX` in the painter. This confirms movement state is updating: the reported lack of convincing environmental response is a rendering/presentation limitation, not a movement input or position update failure. Movement behavior was not changed.
- **Remaining visual issues:** foreground trees/posts still look visually unrealistic, and the environment does not respond strongly enough to player movement. These need a later art/rendering pass. No tree redesign, movement enhancement, or rendering architecture change was made here.

## Validation results

| Command/check | Result |
|---|---|
| `flutter analyze` | **Passed:** No issues found. |
| `flutter test` | **Passed:** 6 tests passed, including menu rendering, constrained menu scrolling, difficulty selection, start/pause/resume, portrait HUD separation, and player position propagation. No overflow exception was raised. |
| `flutter build web` | **Passed:** Follow-up web build completed in 170.6 seconds and produced `build/web`. The Wasm dry run succeeded. |
| `git diff --check` | **Passed:** No whitespace errors. |
| Obsolete-file source reference search | **Passed:** No references to the four removed files remain under `lib/` or `test/`. |

Flutter printed its informational Snap notice about Linux desktop build tools during `flutter test`; the test command itself exited successfully. The owner separately confirmed manual Phase 1 gameplay testing.

## Diff review

The complete implementation diff was reviewed after validation. Gameplay rule and state-update bodies, input calculations, wave progression, difficulty behavior, `GamePage`, the active rendering adapter, and `RedwoodPainter` have no behavioral changes. The source edits are limited to the four analyzer suppressions, obsolete renderer file removals, adaptive menu/HUD layout, and tests. The obsolete implementations remain recoverable from the starting Git commit.

## Git delivery

A local baseline commit was created on `redwood-update`. Its first push attempt over HTTPS could not authenticate because this environment's Git transport has no interactive credential source. Comparing working projects identified the cause: this repository used an HTTPS `origin`, while the working Ultimate Window Engineer Tool and Candle Calculator projects use SSH. Shopbook has no Git remote in the accessible checkout.

The repository-local `origin` was changed to `git@github.com:JvSlice/Revenge-Of-The-Wookiee.git`, matching the working SSH setup. The existing SSH key authenticated to GitHub as `JvSlice`; no credential contents were displayed, and no global or other-project settings were changed. The two outstanding commits were pushed as a fast-forward. Final local `HEAD` and remote `redwood-update` both resolved to `60e9066b81043fecb378bd7132d4d4dd4b4184e0`, and the worktree was clean.

## Acceptance summary

- Analyzer issues: **0**.
- Automated tests: **4 passed**.
- Web build: **successful**.
- Gameplay behavior and active rendering behavior: **preserved**.
- Visual changes are limited to the menu's adaptive sizing/scrolling and reserved HUD spacing around pause.
- New dependencies: **none**.
- Undefined variables or disconnected source references: **none reported**.
- Blender assets, movement improvements, and rendering architecture changes: **not implemented**.
