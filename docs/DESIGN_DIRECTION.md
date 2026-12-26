# Visual direction — Phase 1: the board (approved)

Premium, sophisticated, adult audience. No candy colours, cartoon eyes, emoji, stickers or clutter.

## Themes
| Theme | Material | Frame | Snakes | Ladders |
|---|---|---|---|---|
| **Verdant Atelier** (light) | ivory ceramic tiles, soft sheen | walnut with a brass inlay line | muted botanical tones: moss, ochre, slate teal, aubergine | oak with brass pegs |
| **Nocturne** (dark) | midnight lacquer, gloss on the upper half of each tile | blackened steel with a cool hairline and a faint edge glow | jewel tones: jade, amber, ice, mauve | brushed steel with brass rivets |
| **Relic** (dark) | warm cream and cool grey checker tiles with subtle chiselled bevels and deterministic specks | carved teak with a brass hairline and recessed groove | verdigris, sienna, sand, slate | teak with rope lashing and bronze caps |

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


## Jungle UI kit (Jungle 1D)

All screen backgrounds use a layered temple-jungle scene with canopy leaves, side vines, distant stonework and a rope-ladder perimeter. Section headers are rope-suspended carved plank signs with leaf accents. Panels use warm carved timber, inset edging and restrained depth; primary, gold, teal and secondary actions are carved-wood buttons with readable ivory labels. The UI remains responsive and keeps the existing navigation, controls, settings and game rules unchanged.


## Jungle board materials (Jungle 1E)

The Relic/Jungle board uses alternating warm-cream and cool-grey stone tiles, with restrained directional highlights, dark lower bevels and deterministic fine weathering. Start and finish squares retain distinct muted moss and aged-gold accents. The surrounding frame is carved teak with layered shadow, a recessed dark groove, a fine brass inlay and subtle deterministic grain marks. The board remains a 10×10 playable grid; numbering, snake/ladder geometry, pawn placement and game rules are unchanged.
