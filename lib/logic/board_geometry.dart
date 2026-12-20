/// A cell on the 10 x 10 board. [row] 0 is the bottom row.
class Cell {
  const Cell(this.col, this.row);
  final int col;
  final int row;
}

/// Zig-zag numbering: square 1 is bottom-left, row 0 runs left to right,
/// row 1 right to left, and so on up to square 100 at the top-left.
class BoardGeometry {
  BoardGeometry._();

  static const int size = 10;
  static const int squares = 100;

  static Cell cellOf(int square) {
    final s = square < 1 ? 1 : (square > squares ? squares : square);
    final row = (s - 1) ~/ size;
    final index = (s - 1) % size;
    final col = row.isEven ? index : size - 1 - index;
    return Cell(col, row);
  }

  static int squareAt(int col, int row) {
    final index = row.isEven ? col : size - 1 - col;
    return row * size + index + 1;
  }
}
