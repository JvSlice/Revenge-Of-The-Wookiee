# Revenge of the Wookiee — Development Restart Assessment

**Assessment date:** 2026-12-18  
**Branch assessed:** `redwood-update`  
**Scope:** Repository audit and rendering technology assessment. No gameplay, architecture, dependency, or asset changes were made as part of the assessment.

## 1. Current project status

- Branch `redwood-update` tracks `origin/redwood-update`; the worktree was clean during the audit.
- Latest commit: `db3f212` — “Update redwood_painter.dart” (May 7, 2026).
- Recent commits focus on rendering and movement. The repository has only a generic Flutter starter README and no substantive development notes, roadmap, or issue log.
- The project is a Flutter wave combat game with touch controls, difficulty modes, enemy waves, and a custom painter. It has platform scaffolding for Android, iOS, desktop, and web.
- The only declared game asset is a 3.2 MB forest background image.

## 2. Existing architecture

| Area | Current implementation |
|---|---|
| Gameplay | `lib/game/game_logic.dart` updates waves, enemies, projectiles, shots, score, health, and game state. |
| Input and projection | `lib/game/game_input_and_projection.dart` handles touch sticks, firing, player and aim positions, and distance-to-screen projection. |
| Rendering adapter | `lib/game/game_rendering_adapter.dart` builds a Flutter stack with the forest image, painter, and gameplay data. |
| Main renderer | `lib/ui/redwood_painter.dart` draws lighting, atmosphere, particles, foreground posts, enemies, projectiles, traces, crosshair, weapon, and boss health. |
| Enemy rendering | Enemies are sorted by distance and drawn as geometric shapes. Apparent size and vertical position depend on distance. |
| Weapon rendering | The weapon is drawn from basic Flutter canvas shapes; bob and firing movement are small offsets. |
| Environment rendering | One background image sits behind gradients, light shafts, fog, particles, and procedural foreground shapes. |
| Asset management | Flutter assets are declared in `pubspec.yaml`; the forest image is the only registered image. |
| Travel system | The painter and older rendering code have travel-turn fields, but the active adapter always passes `isTraveling: false`. There is no integrated travel movement. |

### Refactoring boundaries

The earlier refactoring boundaries are only partly established. Gameplay, input, and the active rendering adapter are split into Dart `part` files, so they remain extensions of one `GamePage` state object. `lib/game/game_render_data.dart` contains older adapter code, while files in `lib/ui/redwood/` refer to a `GameRenderData` type they cannot currently resolve. The active painter duplicates some of that older rendering logic. These competing paths are a major source of analyzer errors and make it unclear which boundary was intended to be maintained.

## 3. Build and test results

The installed SDK reports **Flutter 3.41.1 and Dart 3.11.0**. Dart 3.11 meets the project’s declared `^3.11.0` SDK constraint. The lockfile has a Flutter minimum of 3.18. No dependency upgrades were attempted.

- **`flutter analyze`:** failed with **67 issues**. Many are errors in older rendering files: unresolved `GameRenderData`, invalid imports of `part` files, and undefined members. There are also warnings about protected `setState` calls in the logic extension.
- **`flutter test`:** failed. The only test is the unchanged Flutter starter counter test, which expects UI that this game does not have. It also surfaced a menu `RenderFlex` overflow of 196 pixels at the test viewport size.
- **`flutter build web --no-wasm-dry-run`:** succeeded and produced `build/web` after about 183 seconds. The default build attempt failed inside `dart2js` after about 181 seconds with process exit code `-2`; the retry succeeded.
- **Development server:** could not be started. Flutter’s Snap launcher failed with “cannot track application process.” No listener was found on the checked common ports before the start attempt.
- **Git status after validation:** clean.

The long build times and inconsistent Snap launcher behavior make this environment’s baseline less reliable than the successful build alone suggests.

## 4. Existing problems and graphics assessment

### Why movement feels static or artificial

The motion cues do not describe one coherent moving camera:

- The background is a fixed image in the active adapter. A separate older adapter contains scale and horizontal-shift behavior, but is not the one the game uses.
- `worldZ` advances at a fixed rate while gameplay is running, regardless of player input. Particles and haze respond to that clock, which can look like ambient animation rather than forward travel.
- Foreground posts shift with horizontal player position, but otherwise lack world-depth progression. Near-motion streaks loop at fixed screen locations instead of following a consistent perspective path.
- Enemies approach through their distance values, but screen projection is simplified: vertical placement interpolates linearly while size uses an inverse-distance calculation.
- Weapon bob is driven by elapsed time, with a small additional rate while moving. It does not reflect a grounded step cycle or camera motion.
- Available travel-turn effects are disabled in active rendering.

Together, these create layered motion effects without a shared camera or environment model. Increasing their amplitudes would likely make the image busier without making movement feel more physical.

### Other visual limitations

- **Forest:** The background image is detailed, but it is a single flat view. Cropping and scaling cannot reveal depth or create convincing forward travel.
- **Foreground:** Posts are simple geometric shapes over a photographic environment, which can make them look detached from the scene.
- **Lighting and fog:** Gradients, shafts, and haze add mood, but remain screen-space overlays rather than lighting that responds to depth or objects.
- **Particles:** They are procedurally generated and loop across the image. They provide activity, but little depth information.
- **Enemies and weapon:** Both are canvas geometry without textured materials or animation. Enemy types have gameplay differences but limited visual distinction.

Flutter’s `CustomPainter` supports direct canvas drawing and repaint control, so it can remain useful for UI and simple effects. It does not supply a camera, 3D world, or asset-animation pipeline by itself. [Flutter CustomPainter](https://api.flutter.dev/flutter/rendering/CustomPainter-class.html)

## 5. Rendering technology comparison

| Approach | Visual potential | Effort and maintenance | Mobile, web, and Raspberry Pi considerations |
|---|---|---|---|
| **Continue with CustomPainter** | Good for stylized 2D art and screen effects; limited for natural depth and character animation unless assets are introduced. | Lowest migration cost, but more hand-drawn painter logic risks repeating the current pattern. | Retains existing Flutter targets. Web already builds, though slowly in this environment. Performance depends on painter workload and image handling. |
| **Blender-rendered sprites with Flutter renderer** | Strong improvement potential: textured enemies, weapon, foliage, foreground props, and animated sprite sheets while retaining the current screen-space style. | Moderate asset-production and integration effort. Flutter needs image/sprite loading and animation support, but gameplay can remain in place. | Uses ordinary images and suits current mobile and web targets. Raspberry Pi browser performance should be tested with realistic texture sizes and draw counts. |
| **Add a compatible 3D layer** | Highest depth and lighting potential without immediately replacing all Flutter UI. | High integration risk. Flutter and a 3D renderer would need to share timing, input, rendering surfaces, asset loading, and platform behavior. No 3D layer is configured in this repository. | Compatibility and performance would vary by backend and target. Web and Raspberry Pi support must be proven before relying on it. |
| **Move rendering to a game engine** | High potential for real 3D scenes, animation, materials, lighting, and editor-driven environment work. | Highest short-term effort: gameplay behavior, input, and UI would need to be ported or bridged. Better built-in tools may reduce later rendering maintenance. | Godot has mobile and web rendering paths, but web export relies on WebGL 2.0 and its Compatibility renderer; browser and platform limits matter. [Renderer overview](https://docs.godotengine.org/en/latest/tutorials/rendering/renderers.html), [web export](https://docs.godotengine.org/en/4.0/tutorials/export/exporting_for_web.html) |

Flame is a possible incremental Flutter option for sprites, animations, and a game loop, and it can remain inside a Flutter widget tree. Adopting it would still be an architectural change requiring approval; it is not needed simply to import pre-rendered images. [Flame overview](https://docs.flame-engine.org/latest/index.html), [Flame GameWidget](https://docs.flame-engine.org/latest/flame/game_widget.html)

## 6. Blender integration and recommended direction

A scripted Blender asset workflow is practical. Blender can produce textured environment pieces, weapon and enemy turnarounds, animation frames, and modular forest elements. A script can set up repeated cameras, materials, and render settings, then export transparent PNGs or sprite sheets for Flutter. For 3D scene exchange, glTF carries scene hierarchy, materials, meshes, and animation data. [Khronos glTF 2.0 specification](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.pdf)

**Recommended direction:** first evaluate a deliberate **2.5D asset-led rendering pass** within Flutter. Use Blender to create a designed set of depth-layered forest elements, textured enemies, and a detailed weapon, with animation frames where useful. This offers a meaningful visual step while preserving existing gameplay behavior and the cross-platform Flutter app. It also avoids committing to a full engine migration before there is a validated need.

The key is a cohesive environment and motion design—depth layers, parallax tied to player movement, foreground passage, and consistent enemy scale—not a longer sequence of isolated painter tweaks. If that approach cannot meet the intended visual target, a small 3D or dedicated-engine prototype can be evaluated as a separate approval decision.

## 7. Proposed implementation phases

1. **Owner direction:** agree on the 2.5D target, art style, and priority devices.
2. **Rendering prototype:** create a representative Blender forest segment, one enemy, and the weapon as layered assets; evaluate scale, animation, and performance in the existing app.
3. **Approved integration plan:** define asset formats and a clean rendering boundary while preserving gameplay logic and input behavior.
4. **Environment and enemy production:** build modular forest layers and visually distinct enemy assets, then test parallax, perspective, and animation on target devices.
5. **Decision gate:** compare the finished 2.5D prototype against a small 3D proof of concept only if the visual target still calls for real geometry and lighting.
6. **Baseline recovery:** after approval, address stale renderer files, the starter test, and menu overflow as separately scoped maintenance work.

## 8. Decisions requiring owner approval

- Approve the recommended Blender-assisted 2.5D direction, or request a 3D/game-engine prototype first.
- Set the desired visual style and primary performance targets, especially browser and Raspberry Pi expectations.
- Approve any architecture changes needed to integrate assets and repair the divergent rendering paths.
- Approve later dependency changes if a rendering library or engine bridge is selected.
- Decide whether the current test and menu layout issues should be corrected as a separate maintenance task.

**Assessment complete. No proposed improvements were implemented as part of this audit.**
