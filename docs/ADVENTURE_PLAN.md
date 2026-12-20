# Full-Screen Adventure Board — Revision Plan

**Status:** DRAFT — documentation only; implementation is blocked pending explicit owner approval.  
**Repository baseline:** Phase 1 PR #5, head `1033a1c45a0870b492e463b27f5490ddf267f34f` (open, Draft; CI green).  
**Planning branch:** `docs/premium-experience-plan` (PR #4, open Draft into `main`).  
**Scope:** Revise Phase 1 board composition and add a separately selectable Adventure ruleset. Dice-throw animation remains deferred; this document does not authorize implementation.

## 1. Owner feedback and design goals

The Phase 1 APK was tested by the owner. Two issues block acceptance:

1. The board is too small. It must become the dominant, near-edge-to-edge element and must not be reduced to make room for player chips, a separate dice row or decorative UI.
2. The game needs a stronger sense of adventure: original, atmospheric worlds and meaningful board events that make turns feel like progress through a dangerous place.

This revision keeps the 10×10 board and Classic rules intact. The board is the hero; player information and the die become compact overlays attached to its frame. Adventure is an optional ruleset, not a replacement for Classic.

**Non-goals in this revision:** dice throw/tumble/bounce animation, intro/dashboard redesign, online multiplayer, new engine/framework, paid asset packs, or changes to Classic gameplay.

## 2. Full-screen board composition

### Layout contract

- Use the full **safe-area width** as the primary sizing constraint. On a 360 logical-pixel-wide phone, the square board target is at least 96% of the measured safe width (approximately 346 logical pixels before any device-specific safe inset); it must not be reduced by reserving vertical bands for player cards or a dice strip.
- The board is square. Its side is calculated from safe width first, then checked against safe height. If an unusual short landscape/compact viewport cannot satisfy both, use a documented compact overlay mode; do not silently shrink the board to make room for chrome.
- Respect display cut-outs and gesture/navigation insets with SafeArea. The board may visually extend to the safe-area edges, but must not paint under a notch or gesture bar.
- No persistent header/footer row consumes board height. Back, menu, theme and settings actions become small frame controls or a compact overlay. They must remain accessible and have practical touch targets.
- Player information is anchored to the board's four corners/frame: avatar, short name, human/CPU status, position and active-turn glow. Use translucent, high-contrast compact plaques with constrained text. Do not reserve a separate row above or below the board.
- The die is painted on the board/frame at the active player's corner. Its hit target is at least 48×48 logical pixels, and it must not cover square numbers or token destinations. This revision retains the existing static die/result behaviour only; no throw animation.
- All 100 square numbers remain visible and readable at rest. Preserve existing readability test thresholds. No perspective or overlay may cause a threshold regression.
- Flat View remains. Reduce Effects remains. Add **Board zoom/tilt** with a full-width default and gentle tilt default; zoom changes must never reduce the board below the width contract. Provide a flat/zero-tilt setting and respect system reduced motion.
- Scenic art is painted behind and around the board, never over the number plates or token hit regions.

### 2-player overlay mockup

```text
┌──────────────────────────── SAFE AREA ────────────────────────────┐
│ [P1 avatar · ACTIVE · position]                         [menu]     │
│ ┌───────────────────────────────────────────────────────────────┐ │
│ │                                                               │ │
│ │                    FULL-WIDTH SQUARE BOARD                    │ │
│ │                                                               │ │
│ │  die at active corner                           [P2 avatar]   │ │
│ │                                                               │ │
│ └───────────────────────────────────────────────────────────────┘ │
│ [compact status / result banner, overlays frame only]             │
└───────────────────────────────────────────────────────────────────┘
```

Two player plaques occupy opposing corners. The lower plaque must not create a bottom control bar; it overlays the frame.

### 3-player overlay mockup

```text
┌──────────────────────────── SAFE AREA ────────────────────────────┐
│ [P1 · ACTIVE]                                      [P2 · CPU]     │
│ ┌───────────────────────────────────────────────────────────────┐ │
│ │                                                               │ │
│ │                    FULL-WIDTH SQUARE BOARD                    │ │
│ │                                                               │ │
│ │   [die at active corner]                                      │ │
│ │                                                               │ │
│ └───────────────────────────────────────────────────────────────┘ │
│                         [P3 · position]                           │
└───────────────────────────────────────────────────────────────────┘
```

Two top corner plaques and one bottom-centre plaque. The bottom plaque overlays the frame, not a reserved layout row.

### 4-player overlay mockup

```text
┌──────────────────────────── SAFE AREA ────────────────────────────┐
│ [P1 · ACTIVE]                                      [P2 · CPU]     │
│ ┌───────────────────────────────────────────────────────────────┐ │
│ │                                                               │ │
│ │                    FULL-WIDTH SQUARE BOARD                    │ │
│ │                                                               │ │
│ │                                                               │ │
│ └───────────────────────────────────────────────────────────────┘ │
│ [P4 · position]                                  [P3 · position] │
└───────────────────────────────────────────────────────────────────┘
```

One plaque per corner. Plaques may overlap only the decorative outer frame, never the playable grid. If the frame cannot hold a plaque at 320 logical pixels, use a smaller avatar/name/status plaque and expose secondary details through semantics/tap; do not shrink the board.

### Layout tests and acceptance

Add widget/layout tests for every player count (2, 3, 4) at:

- 320×568
- 360×640
- 411×891
- 800×1280 tablet (or the repository's agreed representative tablet viewport)

For each combination assert:

1. Board width is at least **96% of safe-area width**, unless the test explicitly exercises a documented device inset; then use 96% of the measured safe width.
2. Board width and height are equal within the existing layout tolerance.
3. No RenderFlex/RenderBox overflow, clipped player plaque, clipped die hit target or unsafe-area intrusion.
4. All 100 number labels remain present and satisfy the existing painter/readability thresholds. Do not lower or delete the current 320×568 readability assertions.
5. Player plaques and die do not cover the playable grid or each other.
6. Flat View, Reduce Effects and Board zoom/tilt preserve the width and readability contract.

The current Phase 1 calculation uses `min(w - 20, h - 168)`; that reserved vertical allowance is the key composition constraint to remove. The revised calculation must be driven by safe width, with UI chrome layered over the board rather than subtracted from it.

## 3. Mode selector and compatibility

Add a clear mode selector at game setup:

- **Classic:** original snakes and ladders only. Existing board layout, snakes/ladders, exact-finish rule, turn order, dice rules and winner behaviour remain unchanged. No Adventure squares or effects are applied.
- **Adventure:** same core movement and win rules, plus deterministic special-square effects described below.

Mode must be stored in the game configuration and passed explicitly to the pure Dart rules layer. A Classic game must not consume Adventure layout generation or effect state. Existing Classic tests remain unchanged and continue to pass; add regression tests that compare Classic moves before and after the mode introduction.

## 4. Adventure rules — proposed final set

Keep the first Adventure release deliberately small: **Checkpoint, Treasure, Trap and Portal**. Do not include Storm/Fog or player swapping in this revision. Those effects add turn-order and fairness complexity without improving the core loop enough to justify the risk.

All Adventure rules live in pure Dart under `lib/logic`; no Flutter imports, UI state, clocks, random global state or platform APIs. Given the same board-layout seed and game inputs, generated specials and outcomes must be deterministic.

### 4.1 Checkpoint — safe progress

- Place **4 checkpoints** on eligible interior squares.
- A player's latest checkpoint is recorded when their forward movement path lands on or crosses that square. The checkpoint record persists for that player's game.
- When a player lands exactly on a snake head, the snake would normally send them to its tail. If that player has previously passed a checkpoint below the snake head, they stop at their most recently passed checkpoint instead. If no such checkpoint has been passed, the snake behaves exactly as in Classic.
- A checkpoint does not block ladders, portals or normal movement. Checkpoint protection is consumed only by the snake event; the recorded checkpoint remains active for later snake events.
- The checkpoint square itself is safe and cannot also be a snake head/tail, ladder endpoint, portal, treasure or trap.

This is the chosen interpretation of “last checkpoint passed”; it rewards forward progress without creating an invulnerable region or changing Classic snakes.

### 4.2 Treasure — small positive momentum

- Place **3 treasure squares**.
- On landing, move forward **2 squares**, capped at 100 and subject to the existing exact-finish rule. If the bonus movement would overshoot 100 under exact-finish rules, no bonus movement occurs.
- Treasure resolves once per turn. It cannot trigger another treasure, trap, portal or snake/ladder chain during the bonus displacement.
- Treasure does not grant an extra roll; this keeps turn economy and six-roll rules unchanged.

### 4.3 Trap — small setback

- Place **3 trap squares**.
- On landing, move backward **2 squares**, floored at square 1.
- Trap resolves once per turn and cannot chain into another special square or snake/ladder.
- It does not skip a turn and does not remove a player's checkpoint record.

### 4.4 Portal pair — bounded relocation

- Place **2 portal pairs** (4 endpoints total). Each pair has a fixed, deterministic destination.
- One pair sends the player forward; one sends the player backward. Distances are bounded (proposed 6–10 squares) and endpoints are separated enough to make the direction visually clear.
- A portal triggers only when a player lands exactly on an endpoint. The destination is final for that turn; it cannot trigger another portal or any other special effect.
- Portals cannot be placed on square 1 or 100, nor on any snake/ladder endpoint or other special square.

### 4.5 Board caps, ordering and generation constraints

Adventure board cap: **14 special cells maximum** (4 checkpoints + 3 treasure + 3 trap + 4 portal endpoints). This is a hard cap, not a target to exceed.

- Exclude squares 1 and 100 and a small protected start/finish buffer (proposed 2–5 and 96–99) from special placement.
- No two specials may overlap. No special may overlap a snake or ladder endpoint. Prefer a minimum separation of 2 squares between special cells.
- Use a seeded PRNG with an explicit algorithm/version so a seed is reproducible across app versions. Do not use `Random()` without an injected seed.
- Generate portal pairs as directed pairs with bounded distance. The directed portal graph must be acyclic; portal destinations cannot be portal sources.
- Resolve at most one Adventure effect per turn, in a documented priority order. The selected rules above make the landing effect terminal for that turn; a displacement does not cascade into more effects.
- Preserve the existing snakes/ladders layout and Classic movement resolver. Adventure effects are an additional deterministic layer and must not mutate the Classic board.
- Validate each generated layout: exact counts, no overlap, endpoint exclusions, portal acyclicity, all positions 1–100 remain reachable under normal dice movement, and the goal remains reachable. Reject and deterministically retry invalid candidates using a bounded retry count; if generation exhausts retries, use a known-valid seeded fallback layout.
- No effect can move a player below 1 or above 100. Existing exact-finish semantics remain authoritative.
- The UI legend must show four clear symbols and one-line explanations. Effect banners are short, high-contrast and dismiss/expire without blocking the next input.

## 5. Balance and simulation plan

No balance numbers are claimed yet: the new Dart rules do not exist, so measured simulation results cannot honestly be reported in a plan-only change.

After implementation, add deterministic simulation tests that:

1. Generate at least **10,000 distinct layout seeds** with the documented PRNG.
2. Run at least **1,000 complete games per mode/board preset combination** using deterministic dice streams; include 2-, 3- and 4-player games.
3. Compare Classic and Adventure on mean, median, 90th and 95th percentile turns-to-win, game-length distribution, special-trigger frequency, snake losses prevented by checkpoints, and generation retry/fallback rate.
4. Assert every simulated game reaches a winner within a hard cap of **200 turns**; assert no player position leaves 1–100 and no portal cycle occurs.
5. Set a provisional balance target: Adventure mean game length should remain within **±15%** of the Classic baseline for the same seed/player-count/preset cohort. If it falls outside, adjust counts/distances and rerun the full deterministic suite.
6. Publish actual sample size, average/median/p95 turns and min/max turns in the implementation PR. The test must fail if the layout is unsolvable or a game exceeds the cap; do not report a target as a measured result.

The 200-turn cap is a test safety bound, not an in-game turn limit. The simulation should record seeds for any outlier so the case can be reproduced exactly.

## 6. Scenic worlds — original code/vector art only

Create a complete scenic environment behind and around the board. The environment must frame the board without reducing its width or competing with number contrast. Draw with Flutter Canvas/paths/gradients or original vector primitives. Do not trace, reproduce or import artwork from another game, film, book, stock pack or franchise.

### Verdant Atelier — misty rainforest

- Deep layered canopy silhouettes, a winding river visible around the board perimeter, giant roots framing the corners and a few distant waterfalls.
- Fireflies, humid mist bands, leaf silhouettes and warm shafts of light. Use subtle parallax only where it does not affect board layout.
- Board language: vine bridges and living-root ladders; snakes use botanical patterns and leaf-like scale motifs; checkpoints are carved seed-stones; treasure is an old brass reliquary; traps are root snares; portals are luminous tree hollows.

### Nocturne — haunted swamp and forgotten ruins

- Moonlit marsh water, broken graveyard-style stone ruins, distant crooked trees, low fog, faint glowing eyes in the far background, and occasional bats or owls crossing the sky.
- Board language: cracked slate and cold metal; ladders become corroded stairways/rope climbs; snakes have eerie bioluminescent markings; checkpoints are moonstone shrines; treasure is a sealed lantern chest; traps are sinking bog marks; portals are spectral gates.
- Atmosphere should feel eerie and tense, not graphic. Glowing eyes remain background decoration, not threatening close-up creatures.

### Relic — lost desert temple

- Layered dunes, sandstone cliffs, a distant temple silhouette, drifting sandstorm ribbons, scarab-shaped torch lights, a damaged bridge and restrained lava glow at the far edges.
- Board language: sandstone steps and rope bridges; snakes use desert-stone scale patterns; checkpoints are carved obelisks; treasure is a bronze sun reliquary; traps are collapsing floor tiles; portals are ancient ring gates.
- Lava is distant environmental lighting only; no burning or injury imagery.

### Original character continuity

Retain the six existing original characters: Ember Fox, Luna Owl, Mossy Turtle, Coral Axolotl, Bolt Robot and Maple Panda. Retain Slinky snakes. Add reactions as small original drawn expressions/poses: anticipation, caution/fear, relief, surprise and celebration. Do not redesign or replace the cast as part of this plan.

## 7. Ambient motion and content-rating guard rails

Atmosphere is continuous but low intensity: slow fog drift, subtle firefly/ember motion, occasional leaf fall, torch flicker and very rare distant lightning. Ambient motion must never obscure the board, numbers, players or effect banners.

- Reduce Effects disables particles, parallax, strong glows, camera shake and weather bursts; keep static scenic layers and all gameplay cues.
- Respect system reduced-motion: freeze ambient loops or replace them with a static frame. No flashing or rapid luminance changes.
- Lightning, when enabled, is rare, brief and low-contrast; avoid repeated full-screen flashes.
- No blood, gore, dismemberment, realistic human injury, weapons violence, frightening injury depictions or harsh scream samples.
- Snake encounter: use a stylized lunge/shadow sweep, brief non-graphic board shake and a soft thump/whoosh; no bite wound or injury. Falling token: dust puff and character reaction, not impact injury.
- Audio cues are original/synthesized and moderate in loudness. A scream-like cue, if ever used, must be an abstract airy creature/whistle sound, not a human scream and never harsh.
- Aim for a broadly teen / Everyone 10+ tone, but the actual Google Play content rating is determined by the final app questionnaire and review, not guaranteed by this design document.

## 8. Performance, rendering and APK-size plan

**Performance target:** 60 fps on a representative mid-range Android device during ordinary play and ambient effects. This is a target to measure, not a current result.

- Pre-render immutable scenic background layers once per theme/size using cached `ui.Image` or a static `RepaintBoundary`. Dispose cached images when theme/size changes and on teardown.
- Separate static world art, board tiles/numbers, token layer and ambient effects into independent paint/repaint regions. Only ambient elements should repaint during idle scenery motion.
- Cache deterministic paths, gradients and texture seeds. Never generate random texture or rebuild expensive geometry every frame.
- Keep the board and number layers static; overlay corner plaques and die in small repaint regions. Do not repaint the scenic world when a token moves.
- Cap particle counts, blur radii and simultaneous translucent layers. Avoid large per-frame `saveLayer` use. Provide a simple static fallback for devices that struggle.
- Reduce Effects and system reduced-motion must remove expensive loops/effects without changing gameplay logic.
- Add no large image, video, model or font bundles. Prefer code/vector scenery. If an external asset is later proposed, stop for owner approval, justify its size and licence, and record it in `docs/ASSETS_LICENSES.md` before use.
- Baseline APK: **50.4 MB** (owner-provided reference). Record exact baseline bytes from the matching Phase 1 artifact before implementation. For each PR report APK bytes and delta in bytes/MB. No size estimate is presented as a measured result.
- Profile on a real mid-range Android phone in profile/release mode. Report frame-time distribution, janky frames and memory. Widget tests and CI builds do not prove 60 fps.

## 9. Risks and mitigations

| Risk | Why it matters | Mitigation / acceptance evidence |
|---|---|---|
| Full-width board conflicts with four corner overlays | At 320×568, corners and number cells are dense | Plaques live on the decorative frame; use compact labels and semantics; assert 96% safe-width and no overlap at all required sizes |
| Board numbers become too small or obscured | Full-screen composition is pointless if the grid is unreadable | Preserve current thresholds; test all 100 labels and screenshot at 320×568 and 360×640 |
| Scenic art competes with the board | Busy contrast reduces readability and touch accuracy | Keep scenery behind board; opaque number plates; low-detail perimeter composition |
| Adventure effects alter Classic | Existing players expect the original game | Separate mode enum/config and pure rules layer; Classic regression suite unchanged |
| Specials create loops or runaway chains | Games may become unwinnable or excessively long | Terminal one-effect-per-turn rule; acyclic portals; bounded generation/retries; deterministic simulation and 200-turn safety cap |
| Adventure is unfair or too slow | Special squares can dominate dice/skill variance | Low fixed counts, small deltas, checkpoint only protects prior progress; compare against Classic within ±15% mean-turn target |
| Painter/ambient motion drops frame rate | Multiple themes and effects can overdraw | Pre-render static scenery; repaint only animated layer; cap effects; profile on device |
| Scary atmosphere exceeds desired rating | Horror cues may become graphic or intense | No gore/injury/weapons; distant stylized threat cues; subdued audio; final store rating remains subject to review |
| Larger APK | Extra assets can push size beyond baseline | Original vector/code art, no large assets; report exact APK byte delta for each accepted build |
| Scope expands into Phase 2 prematurely | Dice animation risks destabilizing gameplay while layout/rules are changing | Explicitly exclude dice throw animation; retain static die until separate approval |

## 10. Implementation sequence and approval gates

This document is the only deliverable in the current step. No Dart, painter, settings, test, asset, dependency, workflow or app code changes are included.

After explicit owner approval, implement in small reviewable steps on `feat/premium-table-phase1` or a branch stacked on it:

1. **Revision A — full-width layout only:** safe-area sizing, corner overlays, on-board static die, Board zoom/tilt setting, preserve Flat View/Reduce Effects, add the 2/3/4-player viewport matrix tests. Get owner APK review before adding Adventure logic.
2. **Revision B — Adventure rules only:** pure Dart seeded layout/rules, Classic isolation/regression tests, generator validation, deterministic simulations and measured balance report.
3. **Revision C — mode UI and effect feedback:** Classic/Adventure selector, legend and concise banners; no dice throw animation.
4. **Revision D — scenic worlds:** original code/vector environments and matching snake/ladder/special-square motifs; retain the six characters and Slinky snakes.
5. **Revision E — ambient effects/performance audit:** cached static scenery, isolated repaint regions, reduced-effects/reduced-motion paths, device profile and exact APK-size comparison.

Each implementation PR must list exact changed files, actual CI analyze/test/build results and test count, APK artifact link and exact byte size, known gaps, and owner-facing device checks. Do not claim visual quality or 60 fps without device evidence.

**Approval required:** Owner must explicitly approve this plan before any implementation starts. Dice throw/tumble/bounce animation remains out of scope until separately authorized.
