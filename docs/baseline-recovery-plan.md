# Development Baseline Recovery Plan

**Prepared:** 2026-12-20  
**Branch inspected:** `redwood-update`  
**Purpose:** Establish a stable, testable Flutter baseline before a Blender assisted 2.5D rendering prototype. This document records investigation findings and proposed work only.

## 1. Current active architecture

`GamePage` (`lib/game/game_page.dart`) is the single `StatefulWidget` owner of game state. It includes three Dart `part` files: `game_logic.dart`, `game_input_and_projection.dart`, and `game_rendering_adapter.dart`. Logic updates game entities and calls `setState`; the input/projection part handles touch input and maps world positions to screen values.

The visible game path is:

1. `GamePage.build` uses `LayoutBuilder` to size the scene and update touch hit rectangles.
2. A `Listener` forwards pointer events into the input part.
3. `_buildGamePainter` in `game_rendering_adapter.dart` stacks the `forrest_bg.png` image, a dim layer, and `CustomPaint`.
4. `CustomPaint` delegates to `RedwoodPainter` in `lib/ui/redwood_painter.dart`.
5. `RedwoodPainter.paint` draws lighting, atmosphere, particles, near motion, posts, enemies, enemy projectiles, traces, crosshair, weapon, and boss health bar, in that order.
6. `GameHud`, `GameBanner`, `GameMenuOverlay`, `GamePauseOverlay`, and `GameEndOverlay` are Flutter widgets layered above the canvas in the `GamePage` stack.

The live adapter hard-codes travel rendering off (`isTraveling: false`, zero progress and turn). The background is a single fixed image, with no parallax in the active adapter. The input and gameplay behavior are separate from the legacy renderer helpers, although their parts still share the private state class.

### Disconnected/obsolete rendering code

- `lib/game/game_render_data.dart` is an older second rendering adapter, but it has no `part of` directive and is not imported by `GamePage`. It duplicates methods from the active adapter and refers to `_GamePageState` members as though it were a part.
- `lib/ui/redwood/redwood_background_world.dart`, `redwood_combat_layers.dart`, and `redwood_weapon_hud.dart` are an older split painter implementation. They import `game_render_data.dart`, which is a part-like file and cannot be imported as a library. Their required `GameRenderData` type is absent. They are not referenced by any active Dart source except those invalid imports.
- `lib/game/game_rendering_adapter.dart` is active; despite its similar name, it is distinct from the disconnected `game_render_data.dart`.
- `lib/ui/redwood_painter.dart` is the active painter, not obsolete. Its rendering behavior is also duplicated in the disconnected `lib/ui/redwood/` files, but those files are not part of the active path.
- `lib/game/helpers.dart` is imported by the active painter and is not a candidate for removal based on this investigation.

The three `redwood/` helper files and `game_render_data.dart` have no demonstrated runtime callers. They are strong obsolescence candidates, but deletion should follow owner review and preservation of any useful history or ideas. No current assets or dependencies appear to support a separate renderer.

## 2. Analyzer issue categories

`flutter analyze` on the inspected checkout reported **67 issues**. They cluster by root cause as follows:

| Root cause | Count | Files | Interpretation |
|---|---:|---|---|
| `setState` protected-member lint from extension methods | 4 warnings | `lib/game/game_logic.dart` | Logic lives in an extension on `_GamePageState`; analyzer does not treat extension methods as `State` instance members. Not a runtime failure by itself. |
| Disconnected adapter compiled as a standalone library | 36 errors and 2 unused-element warnings | `lib/game/game_render_data.dart` | Missing Flutter imports, unavailable private state type/members, and adapter methods with no callers. These errors all stem from treating this old part-style file as an ordinary library. |
| Legacy renderer imports a non-library and references missing `GameRenderData` | 22 errors | `lib/ui/redwood/redwood_background_world.dart`, `redwood_combat_layers.dart`, `redwood_weapon_hud.dart` | Invalid imports plus unresolved data type produce most diagnostics. The combat helper has two follow-on nullable errors. |
| Follow-on control-flow diagnostics in legacy combat helper | 3 warnings | `lib/ui/redwood/redwood_combat_layers.dart` | Dead code and `Never` receiver reports are consequences of unresolved type/member analysis and should be reassessed after the stale path is removed or repaired. |
| **Total** | **67** |  | **58 errors, 9 warnings** |

The category counts above group the 67 diagnostics by the primary source of failure; specific diagnostics may be downstream effects of another root cause. No analyzer diagnostics were observed in the active painter or current rendering adapter.

## 3. Changes that can preserve gameplay behavior

The following are likely safe when implemented and validated separately:

- Remove the disconnected old adapter and three old painter helpers after confirming no external build/script references. This changes analyzer/build inputs only; none is on the live game path.
- Replace the starter counter test with tests for the actual menu and rendering baseline. Test-only changes do not alter game behavior.
- Fix the menu overflow using scroll/adaptive layout while preserving labels, options, selection callbacks, and start action. This changes presentation only.
- Resolve the four `setState` lint warnings by choosing a maintainable state-method boundary or a narrowly scoped analyzer suppression. Preserve the same state updates and invocation timing. Moving logic wholesale is not required for baseline recovery.
- Add widget keys or test seams only if needed for stable tests; avoid changes to simulation timing, input handling, difficulty values, wave scheduling, or rendering calculations.

These changes still need regression checks. Removing stale files has low runtime risk but a moderate repository/history risk if the files contain intended future work. Refactoring the extension/state boundary has greater regression risk than a targeted lint suppression and should be a separate decision.

## 4. Minimum changes for meaningful automated tests

The existing `test/widget_test.dart` is the generated Flutter counter test and does not describe this app. The assessment records that it fails because it expects the absent counter UI, and that a test viewport exposes a 196 pixel menu `RenderFlex` overflow.

Minimum useful baseline test work:

1. Replace the counter test with a `CanopyDefenseApp`/menu smoke test that asserts the real title, difficulty choices, and start control render.
2. Add a widget test at a constrained viewport that opens the initial menu and asserts no `RenderFlex` overflow. Include a short/tight viewport case once the chosen layout contract is agreed.
3. Exercise difficulty selection and starting a game through the visible controls, asserting the selected mode and transition through observable UI. Keep ticker progression under deterministic test control with `pump`/`pumpAndSettle` choices that do not accidentally wait on the perpetual game ticker.
4. Add focused pure tests for game rules only if the current extension/state coupling can be tested without broad extraction. If not, the smallest enabling refactor is to extract deterministic calculations/rules (wave plan, difficulty-derived health, projection) into standalone functions or a small model with no Flutter widget dependency. Do not extract or rewrite the whole gameplay loop merely to obtain coverage.

No test or code change was performed during this investigation. Once changes are approved, baseline validation should include `flutter analyze`, `flutter test`, and a debug web build (or the project’s agreed target build). Analyzer should report zero issues; widget tests should pass without overflow exceptions; gameplay smoke checks should cover menu-to-play and pause/resume without changing difficulty or wave rules.

## 5. Menu overflow investigation

`GameMenuOverlay` in `lib/game/widgets/game_overlays.dart` places a fixed-width (360 logical pixels) card with 24-pixel padding around a non-scrollable, minimum-size `Column`. The column includes a title, two instruction blocks, three difficulty buttons (including subtitles), spacers, a start button, and version text. The overlay centers this card without constraining it to the available height. At short viewports or landscape dimensions, its intrinsic height exceeds the available height and the column overflows. The assessment’s recorded 196-pixel overflow is consistent with a constrained test viewport.

Recommended fix: constrain card width to available width with horizontal margins, cap card height to the safe available height, and make the card content vertically scrollable while keeping the start action reachable. An alternative is to make some instructional copy responsive/collapsible, but that changes the amount of visible content and should not be the first choice. Preserve all game controls and menu behavior. Test portrait, landscape, and a small viewport.

The exact 196-pixel figure depends on the test viewport and text scale; the assessment did not include those constraints. The reproduction test should capture viewport and text scale explicitly before choosing exact layout thresholds.

## 6. Blender availability

Blender is installed and available in the current environment at `/usr/bin/blender`, version **3.4.1**. A background invocation successfully imported `bpy` and printed `BLENDER_SCRIPT_OK 3.4.1`, so scripted headless asset generation is available. One attempted command also passed `--quit` after the Python expression; Blender interpreted that trailing token as a file path and printed an error, but still executed the expression and exited. Future scripts should use Blender 3.4.1-compatible APIs and place command-line flags in the supported order. No Blender assets were generated and no software was installed.

## 7. Proposed file-by-file changes

| File | Proposed change | Risk |
|---|---|---|
| `lib/game/game_render_data.dart` | Remove after owner confirms the old adapter is abandoned; alternatively, if retained for a future design, exclude its role clearly and repair it only as part of a separately approved renderer architecture. | Low runtime risk because it is disconnected; medium risk of discarding intended experiments or breaking undocumented external references. |
| `lib/ui/redwood/redwood_background_world.dart` | Remove with the old rendering path after confirming it has no intended reuse. | Low runtime risk; medium risk of losing rendering ideas that may inform the 2.5D plan. |
| `lib/ui/redwood/redwood_combat_layers.dart` | Remove with the old rendering path. | Same as above; its analyzer follow-ons should disappear with it. |
| `lib/ui/redwood/redwood_weapon_hud.dart` | Remove with the old rendering path. | Same as above; ensure no asset/design logic is needed later. |
| `lib/game/game_rendering_adapter.dart` | Keep as the active adapter. Consider only naming/documentation clarification; do not change its rendering behavior in baseline recovery. | Renaming or altering this file can create avoidable merge/reference churn; keep it stable. |
| `lib/ui/redwood_painter.dart` | Keep as active painter for baseline. Avoid graphical changes while establishing the baseline. | Any painter cleanup can affect visuals; defer to approved 2.5D integration work. |
| `lib/game/game_logic.dart` | Resolve the four extension `setState` lints with an owner-approved minimal state boundary or narrow diagnostic suppression. | State notification timing could affect UI refresh; preserve behavior and add relevant widget coverage. |
| `lib/game/game_page.dart` | No required behavioral change. Add keys only if widget tests need stable selectors. | Low if keys only; any structural/state change can alter input and ticker behavior. |
| `lib/game/widgets/game_overlays.dart` | Constrain/adapt the menu card and permit vertical scrolling; preserve all copy/options/actions. | Layout changes can obscure controls or change accessibility/navigation; validate small, landscape, and text-scaled viewports. |
| `test/widget_test.dart` | Replace starter counter expectations with app-specific menu, overflow, difficulty selection, and start-flow tests. | Tests can be brittle around animations/ticker; use observable behavior and deterministic pumping. |
| `test/` (possible new focused test file) | Add pure tests for deterministic rules/projection only if a small seam is needed and approved. | Extracting too much can turn test setup into an unintended architecture refactor. |
| `pubspec.yaml`, lockfile | No dependency changes proposed. | Any addition would enlarge platform/build risk and is outside baseline scope. |
| `docs/baseline-recovery-plan.md` | This plan only. | Documentation drift if implementation decisions change. |

## 8. Recommended implementation order

1. Owner reviews the plan and confirms stale renderer deletion versus retention, and the desired lint approach.
2. Record baseline commands and target viewport dimensions; capture the current failing menu overflow and failing starter test as reproducible behavior.
3. Remove or explicitly retire the disconnected renderer files as one isolated cleanup. Run `flutter analyze`; confirm remaining issues are only the four protected-member lints.
4. Fix the four lints using the smallest approved change; run `flutter analyze` again and confirm zero diagnostics.
5. Adapt the menu layout; replace the starter test and add constrained viewport/menu interaction coverage. Run `flutter test` and verify no overflow logs.
6. Add only small pure-rule tests if the owner wants additional gameplay baseline coverage and a test seam can be introduced without altering behavior.
7. Validate with a debug build for the primary target and a web build if web is a supported target. Check `git diff` and `git status`; no commit or push until separately instructed.
8. After the baseline is green, begin the independently approved Blender asset prototype without mixing art integration into baseline cleanup.

## 9. Acceptance criteria and validation procedures

- Active rendering remains `GamePage` → active `game_rendering_adapter.dart` → `RedwoodPainter`; overlays stay above the painter and gameplay/input behavior is unchanged.
- No disconnected renderer source remains in analyzer scope unless explicitly retained with a documented, valid ownership/compilation boundary.
- `flutter analyze` completes with zero issues.
- `flutter test` passes app-specific menu tests; no test output contains a `RenderFlex` overflow.
- The menu remains usable at the agreed portrait, landscape, and small viewport sizes, with difficulty selection and start action reachable.
- Regression checks confirm difficulty values, wave progression, enemy/projectile behavior, controls, pause/resume, and game end flow remain unchanged. Use widget tests where practical and a short manual play check for touch behavior.
- `flutter build web` succeeds if web remains a supported target; check at least one agreed mobile/device build when available. Record toolchain versions and build result.
- Blender background mode can run a project-owned minimal script and write a generated test asset under a temporary output directory. Do this only during the later asset prototype; this investigation verified Blender availability without creating assets.
- The recovery diff contains no gameplay rule, dependency, generated build artifact, or asset changes. No commit/push occurs before instruction.

## 10. Decisions requiring owner approval

- Remove the disconnected adapter and three old painter helper files, or retain and repair them as part of an explicitly selected rendering architecture.
- Resolve the four protected `setState` diagnostics through minimal state-boundary cleanup or narrow lint suppression.
- Approve the exact menu layout behavior for short screens (scrolling card versus selectively condensed content), and the test viewport/text-scale support contract.
- Decide whether baseline coverage should stop at menu/start/pause smoke tests or include pure gameplay-rule tests requiring a small extraction seam.
- Confirm baseline target platforms and toolchain versions for required build validation, especially web/browser and Raspberry Pi expectations.
- Approve Blender-assisted 2.5D asset prototype scope, visual target, and output formats separately from the recovery work.

No game code, dependencies, generated assets, or Git history were modified as part of this investigation.
