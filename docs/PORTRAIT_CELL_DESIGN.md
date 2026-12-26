# Portrait-cell board design note

**Scope:** PR B only. This note is the first change on `feat/portrait-cell-board`, stacked on PR A head `f0d90798c2c6476c413f8dac0c01887628cd81fe`. It changes layout and painter geometry only; no Adventure rules or UI.

## Layout target

Use a portrait board whose width is at least 96% of safe-area width and whose height is at least 70% of safe-area height on tall phones. Calculate width and height independently, then derive `cellW = gridWidth / 10` and `cellH = gridHeight / 10`. A fixed 1:1.25 cell ratio is not tall enough for 412×915: 96% width at 1.25 yields only about 54% of screen height. The layout should therefore use a dynamic cell-height ratio, reaching roughly 1:1.6 on tall phones while remaining closer to 1:1.25 on compact phones and tablets.

Player plaques remain compact corner overlays on the frame / surrounding space. They must not reserve a header or footer row or cover number plates. Keep the top bar, status prompt, Flat View, Reduce Effects and Board zoom/tilt controls.

## Square-cell assumptions to replace

1. **Board container and layout — `lib/ui/screens/game_screen.dart`:** `boardOuterSide`, `boardInnerSide`, the square `SizedBox(width: inner, height: inner)`, board centering, frame radii, and the token layer all assume one side length. Replace with explicit grid width/height and independent x/y positioning. Update token movement and paint coordinates to use both dimensions.
2. **Tiles, frame, START/FINISH and labels — `lib/ui/painters/board_painter.dart`:** `BoardPainter.paint` and `BoardNumbersPainter.paint` use `size.width / 10` as both axes. `_tile`, `_start`, `_finish`, `_label`, gaps, corner radii and stroke widths use one `cell`. Rectangles must use `cellW × cellH`; line widths/radii should use a deliberate minimum-cell scale, not stretch with height.
3. **Number plaques — `NumberChip` in `board_painter.dart`:** `fontSize(cell)` and `rect(square, cell)` use one scalar for x/y placement, plaque width and height. Split into `cellW` and `cellH`; size type and font from the smaller dimension so three-digit/ two-digit labels retain existing readability.
4. **Token boxes — `TokenMetrics` in `board_painter.dart`:** `size(cell)` and `box(..., cell)` currently make a square token box and calculate both axes from one scalar. Compute the cell's pixel origin from `cellW/cellH`, then fit the existing 100×100 `CharacterPainter` design box uniformly inside the cell (no character stretching).
5. **Snake paths and animation — `SnakeGeometry` and `BoardArtPainter` in `lib/ui/painters/board_art_painter.dart`, plus `_hop` / snake movement in `game_screen.dart`:** square-unit centres, the 0.32-cell wave offset, `cell = size.width / 10`, snake width/head dimensions and shadow bounds all assume isotropic cells. Map x and y independently; calculate wave normals and stroke widths in pixel space (or transform the path consistently) so snake bodies remain rounded rather than vertically stretched. Keep token animation positions in a documented coordinate space and use the same transform for painter and animation.
6. **Ladder geometry — `_LadderGeo` and ladder drawing in `board_art_painter.dart`:** endpoints currently multiply both axes by one `cell`; rail half-widths, rung spacing, rail widths, fittings, lift and shadows also use that scalar. Transform endpoint x/y separately and base physical stroke/spacing on `min(cellW, cellH)`.
7. **Character artwork — `CharacterPainter` in `lib/ui/painters/character_painter.dart`:** its internal 100×100 design space is intentionally square. Do not modify its artwork geometry; constrain its destination box with uniform scaling and centre it within the portrait cell.
8. **Player plaques / seat overlays — `_playerChip`, `_tableSeat` and seat placement in `game_screen.dart`:** their fixed dimensions are not cell-scaled, but their current positions are based on a square board's top/bottom bands. Re-anchor the compact plaques to portrait-board corners and verify no overlap with the taller grid or die.
9. **Metrics and tests — `BoardMetrics` in `board_painter.dart`, `test/table_layout_test.dart`, and any painter/geometry tests that reference `NumberChip`, `TokenMetrics`, `SnakeGeometry` or board square-ness:** replace square equality assertions with explicit width and height contracts. Preserve the 96% safe-width floor and all existing number-readability thresholds. Keep 320×568, 360×640, 411×891 and 800×1280 coverage; add 412×915-class coverage for 2, 3 and 4 players.

## Implementation and acceptance

- Use a shared board-size value object or explicit `Size` so every painter and token layer receives the same dimensions.
- Keep the 10×10 zig-zag numbering and Classic snake/ladder destinations unchanged.
- No non-uniform scaling of snake/ladder/character artwork; calculate paths and strokes in the final pixel geometry.
- At tall phone sizes, assert board height ≥70% of safe height and width ≥96% of safe width. At every existing compact viewport, assert no overflow, no plaque/die overlap with number plates, all 100 labels remain readable, and no exceptions occur.
- Preserve Flat View, Reduce Effects and Board zoom/tilt. No new dependencies or external assets.
