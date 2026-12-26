# Visual direction — Phase 1: the board (approved)

Premium, sophisticated, adult audience. No candy colours, cartoon eyes, emoji, stickers or clutter.

## Themes
| Theme | Material | Frame | Snakes | Ladders |
|---|---|---|---|---|
| **Verdant Atelier** (light) | ivory ceramic tiles, soft sheen | walnut with a brass inlay line | muted botanical tones: moss, ochre, slate teal, aubergine | oak with brass pegs |
| **Nocturne** (dark) | midnight lacquer, gloss on the upper half of each tile | blackened steel with a cool hairline and a faint edge glow | jewel tones: jade, amber, ice, mauve | brushed steel with brass rivets |
| **Relic** (dark) | weathered stone, chiselled edge, deterministic specks | bronze with a verdigris inlay | verdigris, sienna, sand, slate | teak with rope lashing and bronze caps |

Exact HEX values live in `lib/theme/game_theme.dart`. Numerals have at least 7:1 contrast on their plaques (enforced by a test).

## Typography
Inter SemiBold and Bold (SIL Open Font License, see `assets/fonts/Inter-LICENSE.txt`), subset to basic Latin (about 25 KB each), with tabular figures. Used for the board numbers and the START / FINISH labels.

## Rendering order (bottom to top)
1. Tiles, grout, START and FINISH
2. Cast shadows, ladders, snakes
3. Opaque screen-space number plaques (minimum 22×20 logical px) on all 100 squares, with numerals at least 12 logical px
4. Tokens, drawn in the lower half of their square so they never touch a plaque

## Performance
Layers 1–3 are static: each sits in a `RepaintBoundary`, is painted once per theme and board, and `shouldRepaint` is false. The cast shadow is a single blurred layer. Only the token layer repaints during animation.

## Out of scope for Phase 1
Home and victory screens, animation overhaul, dice, new features, gameplay changes. These are later phases.


## Pawn placement refinement (Jungle 1C)

On-board pawns use a slightly larger square footprint and a stronger soft grounding shadow. Player lanes are deterministic, symmetric and selected by the 2–4 player count. The full character box remains within its cell and the visible silhouette remains below the number plaque; geometry tests cover all 100 squares at compact portrait and square-cell sizes. This is presentation-only and does not change movement, turn order, presets or Adventure generation.


## Adaptive multi-player pawn layout (Jungle 1C)

One pawn retains the original 1.0-scale, bottom-aligned placement. Shared squares use uniformly scaled square art: 2 players request 0.8 scale and 3–4 players request 0.55, capped only when necessary to preserve the plaque and cell clearances. Multiplayer pawns occupy a centred two-row stagger: the back row is painted first and the front row last (0.1-cell separation for 2 players; 0.2 cell for 3–4 players). Geometry regression tests cover every square (including square 1 explicitly) at 26×42, 30×44, 34×54 and 60×80 logical-pixel cells. Tests measure upper-45% face visibility, box/cell and box/plaque intersections, and normalized pairwise face-centre separation.
