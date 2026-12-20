# Premium experience plan

**Status:** Phase 0 proposal only — no gameplay or UI implementation in this change  
**Planning baseline:** PR #3 head `158a1e5371d62d28391364c2be9e93f473fc20d1` (open, Draft)  
**Target:** Flutter/Dart; portrait phones through tablets; preserve offline play and existing game rules

## 1. Current-state inspection

The proposal is based on the current PR #3 source, not just the earlier screenshots.

- The app already has a 2.4-second animated splash using a scale/fade logo reveal, followed by a fade/slide route. The home screen is still a centred logo and a vertical collection of standard buttons.
- The game screen currently lays out the framed board, then a horizontal `Wrap` of player chips, then a separate dice and ROLL row below it. This is the principal composition to replace.
- The board uses three separate `CustomPainter` layers (tiles, artwork, numbers) and a separately repainted token layer. It has material-inspired colour and shadows, but no camera perspective or raised tile geometry.
- The existing `DiceWidget` rotates one painted face with `Matrix4`; while rolling, its displayed number is changed randomly by the widget. The authoritative game roll is already generated separately by `Dice` or `AiPlayer`. Phase 2 will remove the visual random-number behaviour so the animation can only display the already-decided result.
- Game logic is isolated in `GameEngine`, `Dice`, and `AiPlayer`. Existing modes, board presets, exact-finish rule and extra-turn-on-six rule are to remain authoritative and unchanged.
- The six characters are drawn in code (`Ember Fox`, `Luna Owl`, `Mossy Turtle`, `Coral Axolotl`, `Bolt Robot`, `Maple Panda`). Snake artwork and movement geometry are also code-drawn. These will be retained; no third-party character art will be introduced.
- Sound is currently synthesised in Dart and played through `audioplayers`; haptics use Flutter's platform feedback APIs. Prefer extending these existing facilities over adding audio or animation packages.

The PR #3 board redesign is still a separate Draft PR and has not been merged. This Phase 0 proposal is deliberately a documentation-only PR into `main`. If approved, implementation can be stacked on the accepted premium-board baseline without changing PR #2.

## 2. Technical approach and justification

### Rendering stack

Use **Flutter's existing rendering stack first**:

1. **Board camera:** a single perspective transform around the board's visual centre using `Matrix4` (a small perspective term and adjustable X tilt). Keep the board's logical coordinate system, hit testing, token positions and game rules in untransformed board-local coordinates. The camera transform is presentation-only. Use a flat transform when tilt is disabled or reduced effects are active.
2. **Board materials:** extend the existing `BoardPainter` and `BoardArtPainter` into deterministic, cached paint passes: frame and bevel, tile faces and inset edges, contact shadows/AO approximation, material grain or stone flecks, ladder rail/rung highlights and shadows, and snake body specular highlights. Use one consistent upper-left key light with a restrained fill/rim light. Avoid per-frame random texture generation.
3. **3D dice:** draw a real cube silhouette from six independently transformed face polygons. Project vertices with a perspective matrix, sort visible faces by camera depth (painter's algorithm), shade each face from its normal and the shared light direction, then draw pips in face-local coordinates. This is a deliberately bounded 3D object, not a 3D scene engine.
4. **Animation:** use explicit, short-lived `AnimationController`s (or a small coordinated controller owned by the screen state) with named phases and curves. Dispose every controller. Keep the static board and player seats in `RepaintBoundary`s; animate only the dice, moving token, active-seat treatment, camera nudge and effects. Prefer `CustomPainter(repaint: ...)`/notifiers for high-frequency paint changes rather than rebuilding the full screen.
5. **Shaders:** no shader is required for the first implementation. If profiling proves that a specific material effect cannot be achieved efficiently with Canvas, evaluate a small local GLSL `FragmentProgram` shader, with a non-shader fallback. Shader compilation, device support and warm-up are explicit risks and must be tested on-device.
6. **No Rive/Lottie initially:** the intro and transitions can be built with Flutter animation primitives and original painters. This avoids runtime/dependency and asset-licensing overhead. Do not add Flame for the board-only presentation: it does not provide a true 3D renderer and would duplicate the existing painter/animation architecture. Reconsider Flame only if the effects system becomes a genuine 2D scene with many independently simulated entities. If the Flutter approach cannot meet the measured performance target, stop and present a separately costed Flame/Godot evaluation; do not silently migrate frameworks.

**3D limitation, stated plainly:** Flutter's `Matrix4` and Canvas can deliver convincing perspective, layered depth and a true projected dice cube, but Flutter Canvas is not a depth-buffered 3D engine. The board's depth, bevels and materials will be a carefully lit 2.5D illustration. If the owner expects freely orbitable geometry, physically based materials or arbitrary 3D camera movement, a Godot migration is the honest alternative—with a major rewrite, larger delivery risk and likely larger app footprint. The Phase 0 plan does not promise full 3D geometry.

### Dependencies and assets

- Add **no dependency by default**. Retain Flutter, `audioplayers`, and `shared_preferences`.
- Continue using original, code-drawn characters, snakes and ladders. No copyrighted game art, branded dice, external character packs or copied animations.
- Prefer the existing generated WAV sound effects. Add only original synthesized effects or clearly documented CC0 audio if synthesis cannot provide the needed transient. Record source, author, licence, attribution and file path in `docs/ASSETS_LICENSES.md` before any external sound asset is added.
- Inter remains bundled under its existing SIL Open Font License. Any additional font or asset requires a licence review and an entry in the asset register.
- Keep shaders and procedural textures source-based and small. No large video, 3D model or animation bundles.

## 3. New game-screen composition: the Ludo table

The board becomes the centre of a single table composition. Player seats are anchored to the board's corners/edges, not placed in a row beneath it. The active player's seat has a restrained animated rim, turn prompt and progress information. Other seats show avatar, name, CPU/human status and current square. A countdown/timer is optional and must not create a penalty or alter turn rules.

### Two players — opposing seats

```text
┌─────────────────────────────────────┐
│  [PLAYER 1 · active · roll prompt]   │
│                                     │
│       ┌─────────────────────┐       │
│       │                     │       │
│       │     10 × 10 BOARD   │       │
│       │                     │       │
│       │      ◇ DICE BAY     │       │
│       │                     │       │
│       └─────────────────────┘       │
│                                     │
│  [PLAYER 2 · waiting · square 38]   │
└─────────────────────────────────────┘
```

### Three players — two upper seats, one lower seat

```text
┌─────────────────────────────────────┐
│ [PLAYER 1]                 [PLAYER 2]│
│                                     │
│       ┌─────────────────────┐       │
│       │                     │       │
│       │     10 × 10 BOARD   │       │
│       │                     │       │
│       │      ◇ DICE BAY     │       │
│       │                     │       │
│       └─────────────────────┘       │
│                                     │
│          [PLAYER 3]                 │
└─────────────────────────────────────┘
```

### Four players — one seat at each corner

```text
┌─────────────────────────────────────┐
│ [PLAYER 1]                 [PLAYER 2]│
│                                     │
│       ┌─────────────────────┐       │
│       │                     │       │
│       │     10 × 10 BOARD   │       │
│       │                     │       │
│       │      ◇ DICE BAY     │       │
│       │                     │       │
│       └─────────────────────┘       │
│                                     │
│ [PLAYER 4]                 [PLAYER 3]│
└─────────────────────────────────────┘
```

These are seat-anchor diagrams, not final pixel measurements. Player order follows game turn order clockwise from the upper-left seat. For 3 players the fourth seat remains empty; do not stretch the three seats into a chip row.

### Responsive rules

- Use `SafeArea` and `LayoutBuilder`; calculate the available board side after reserving measured seat bands, header and gesture-safe insets. The board remains square and numbers remain legible.
- At 320×568, compact seat cards to avatar + short name + status/position; move secondary stats into a tap/accessible detail surface. Do not shrink the board below the tested readable cell-size threshold to preserve decorative effects.
- At larger phones and tablets, expand seat cards and board spacing rather than stretching the board cells non-uniformly.
- For two players, place seats opposite each other. For three, use two top corners and one centred bottom seat. For four, use all four corners. Test seat collision, board overlap and safe-area insets at 320×568, 360×640, 412×915, 600×960 and 800×1280.
- The central dice landing area is a temporary, visually integrated medallion over the board's central region. During the short throw only, the die may occlude a small central patch; it must clear before token movement and never obscure the destination number during the move. Keep all 100 numbers visible at rest.
- The dice is launched from the active seat's corner, travels along a bounded arc over the board, bounces with decaying height/spin, and settles in the centre with the preselected result face up. The die itself and the active player's seat are the only roll affordances. Remove the separate dice strip and yellow ROLL button.

## 4. Dice contract and turn sequencing

The game engine owns the result. The visual layer never chooses a roll.

1. On a valid human tap of the active player's seat or die, request one value from `Dice.roll()`. For CPU turns, use the existing `AiPlayer.chooseRoll()`. Validate the value is 1–6.
2. Pass that immutable value to the dice animation. A deterministic face-orientation table maps values 1–6 to the top face. Tests must assert the settled top face equals the logic result for every value.
3. Animate translation, height, spin and damped bounces; use the final segment to interpolate to the exact orientation from the face table. The animation may not call random or game-logic APIs.
4. After the die visibly settles, apply the exact same value to `GameEngine`, then animate the returned `MoveResult`. Preserve the existing extra-turn-on-six, exact-finish, snake/ladder and winner semantics.
5. Disable repeated roll input during the complete roll/move sequence. CPU turns use the same dice animation and result contract. Handle app pause/dispose without leaving a controller or turn locked.

## 5. Animation direction

All timings below are initial tuning targets, not promises; they will be adjusted from device profiling and owner review.

| Moment | Proposed treatment |
|---|---|
| App intro | Original logo reveal: ladder rises, small star/crown light catches, Ember Fox climbs a short section, a light sweep crosses the mark, sparse particles drift; transition into the dashboard. Existing splash is a starting point, not considered complete. |
| Screen transitions | Shared-axis/fade-through transitions with a short depth scale and a restrained theme-colour light wipe. Respect reduced motion. |
| Dashboard | Layered parallax material backdrop, idling original character illustrations, raised/glass-like feature cards, press-depth buttons, animated theme preview carousel and compact stats. No looping effect that competes with the Play action. |
| Dice | Corner launch, tumbling cube with per-face lighting, one or two decaying board contacts, shadow scale/blur response, final face alignment. Original bounce/roll sound and medium haptic at contact. |
| Token hop | Short arc between actual square centres, anticipatory squash, airborne stretch, soft contact shadow and small landing dust/sparkle. |
| Snake | Token follows the existing sampled snake body curve head-to-tail; body gloss/specular remains attached to the curve. Avoid teleporting or a straight-line slide. |
| Ladder | Token climbs along the actual ladder axis with a subtle camera nudge, contact shadow and brief brass/steel glint. |
| Turn change | Active seat rim travels/fades to the next player, with a clear but quiet turn cue and optional original UI tick. |
| Win | Original celebratory light burst, restrained confetti/particles, character pose and a composed winner reveal; no copied celebration assets. |

### Theme-specific material identity

- **Verdant Atelier:** warm ivory ceramic with soft directional sheen; walnut frame with brass bevel/inlay; oak ladders and botanical green snakes; warm dust motes and subtle sunlit glints.
- **Nocturne:** midnight lacquer with cool edge reflections; blackened steel and champagne accents; jewel-toned glossy snakes; sparse teal/cool-white particles and restrained rim light.
- **Relic:** weathered limestone/stone with chipped bevel and fine deterministic mineral variation; bronze/teak frame and rope/bronze ladders; moss/verdigris snakes; low-intensity warm dust and occasional bronze glints.

These are separate material/light/particle recipes, not only different palette values. Effects must remain deterministic in tests and cheap when static.

## 6. Performance and lifecycle plan

**Target:** stable 60 fps during dice and token animation on a representative mid-range Redmi-class Android phone. This is a target to measure, not a result already established.

- Capture baseline release APK size and profile baseline frame timings before adding effects. The previous PR #3 release artifact was reported as **50.4 MB APK**; remeasure the exact baseline artifact before comparing subsequent phases.
- Establish a repeatable profile scenario: four-player game, each theme, dice throw, 6-step hop, snake slide, ladder climb and win effects. Record average and 90th/99th percentile frame time, janky-frame count, memory and APK size.
- Cache immutable `Path` geometry, gradients, image/shader programs and deterministic texture seeds by theme/layout/size. Do not regenerate expensive paths or allocate large particle lists in each paint.
- Keep board and static seats in `RepaintBoundary`; use small repaint regions/notifiers for dice, tokens, seat glow and particles. Avoid rebuilding the entire screen per animation tick.
- Cap simultaneous particles and blur radii; use low-cost painted glows rather than many large `MaskFilter` layers. No per-frame `saveLayer` unless profiling justifies it.
- Detect low-end conditions conservatively and select a lighter effects profile (lower particle count, reduced blur, no parallax/camera nudge). Provide a manual **Reduce effects** option.
- Respect `MediaQuery.disableAnimations`/system reduce-motion: shorten or replace motion with immediate state transitions; never block a game turn waiting for decorative animation.
- Precache/warm up shader programs if introduced; provide a painter fallback if shader compilation fails. Avoid a shader dependency for core gameplay.
- Dispose all controllers, tickers, notifiers, audio players and transient effects. Pause decorative loops when the app is backgrounded or a route is not visible.
- Do not claim 60 fps from widget tests. Use profile-mode device measurements and, if CI has no Android emulator/device with usable GPU metrics, state that limitation explicitly.

## 7. Accessibility and interaction

- Preserve high contrast for every board number in all themes; verify text and active-seat indicators with contrast tests.
- Provide at least 48×48 logical-pixel roll targets on both the die and active seat. Expose semantic labels such as “Roll for [player name]”.
- Do not encode player identity only by colour: retain distinct original avatars and add shape/pattern or numbered markers where needed for colour-blind-safe mode.
- Keep turn status, roll result and player position available to screen readers. Respect text scaling without clipping seat cards.
- Camera tilt is adjustable and has a flat/off setting. Reduce-effects and reduced-motion modes must preserve gameplay feedback and readability.

## 8. Delivery phases and acceptance gates

Every implementation phase is a separate, reviewable Draft PR into `main` or an explicitly documented stack on the previous approved phase. No phase is merged or marked ready without owner instruction.

### Phase 0 — this PR: plan only
- Add this document only.
- No Dart source, dependency, asset, gameplay, settings or workflow changes.
- Wait for owner approval before Phase 1 coding.

### Phase 1 — table layout and static visual depth
- Implement player seat anchors for 2/3/4 players, central square board, perspective/flat camera option foundation, material/bevel/lighting painter passes, and a static projected 3D die on the board.
- Remove the player-chip row and separate under-board dice/ROLL strip.
- Add structural layout tests for 2/3/4 players and small-screen overflow; explicitly load Inter in widget tests that paint text.
- Acceptance: board square and legible at all target sizes; all player seats visible and correctly ordered; dice is a static cube with six correct pips; all existing game modes and game-logic tests pass.

### Phase 2 — interaction and gameplay animation
- Add game-result-first dice throw, deterministic face orientation, roll affordances, original sound/haptics, token hop/snake/ladder animations, camera nudge and landing effects.
- Add logic-to-face tests for values 1–6 and animation lifecycle/pause tests.
- Acceptance: animation result always equals the preselected game result; no duplicate rolls; extra turn on six and all existing movement rules remain unchanged.

### Phase 3 — intro, dashboard and transitions
- Refine the intro into the original ladder/fox/light reveal; build the premium dashboard, character idle motion, theme previews, parallax and shared screen transitions.
- Add navigation, reduced-motion and responsive tests.
- Acceptance: every existing screen remains reachable; no navigation regressions; theme selection and saved state continue to work.

### Phase 4 — celebration, settings, accessibility and polish
- Add win celebration, Reduce effects, camera tilt setting and flat toggle, low-end profile, colour-blind-safe markers, accessibility labels, final performance and APK-size audit.
- Acceptance: device profiling evidence, no overflow, no controller leaks, all tests/analyze/build green, licence register complete and size delta explained.

### Per-phase owner report

Each phase report will include the PR link and exact head SHA; CI run link and actual pub get/analyze/test/release-build results; test count; APK artifact link and APK byte size; file list and rationale; baseline-to-current size delta; known requirements not yet implemented; and 3–5 concrete phone checks. Attach emulator screenshots/recording only if CI can produce them reliably; otherwise state that no emulator visual evidence is available. No visual quality claim substitutes for owner review.

## 9. Risks and decisions requiring owner approval

| Risk | Mitigation / decision |
|---|---|
| Portrait space is tight for four seats plus a legible 10×10 board | Adaptive seat cards and strict board-size/readability floor. If 320×568 cannot fit without compromising legibility, use compact side/edge seats and document the trade-off rather than hide players or numbers. |
| Perspective makes edge numerals smaller | Keep tilt gentle and adjustable; test optical readability and offer flat mode. Avoid perspective that materially distorts the board grid. |
| Flutter Canvas is 2.5D, not a full 3D engine | Use projected geometry for this bounded board/die experience. If owner requires true PBR/free orbit, stop for a Godot migration decision and cost estimate. |
| Many shadows, blur layers and particles can drop frames | Profile each phase; cap effects and provide low-end/reduced-effects rendering. |
| Dice face orientation can disagree with game result | Pure face-orientation mapping and exhaustive 1–6 tests; animation never generates the roll. |
| Animation interruption can desynchronise game state | Separate game result from presentation; pause/dispose-safe controller orchestration and turn-lock tests. |
| External assets can increase size or create licence risk | Prefer procedural/original work and existing synthesized audio; licence review before any external asset. |
| CI may not provide GPU-backed emulator captures or reliable 60-fps data | Keep CI gates for analyze/tests/build/artifact; use owner device/profile traces for GPU performance acceptance. State clearly when evidence is unavailable. |
| App size already ~50.4 MB | Measure exact APK bytes each phase; avoid large engines, video, model packs and animation bundles. Any size increase must be itemised and justified. |

## 10. Phase 0 scope confirmation

This proposal is the complete Phase 0 deliverable. It intentionally does **not** implement the new layout, dice, camera, animation, audio, settings or dashboard. No new dependencies or assets are proposed in Phase 0. Coding begins only after the owner explicitly approves this plan.
