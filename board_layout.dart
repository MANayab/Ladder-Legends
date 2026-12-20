/// Snakes and ladders of one board.
///
/// [snakes] maps head square -> tail square (always downwards).
/// [ladders] maps base square -> top square (always upwards).
class BoardLayout {
  const BoardLayout({
    required this.name,
    required this.snakes,
    required this.ladders,
  });

  final String name;
  final Map<int, int> snakes;
  final Map<int, int> ladders;

  bool isSnakeHead(int square) => snakes.containsKey(square);
  bool isLadderBase(int square) => ladders.containsKey(square);
}
