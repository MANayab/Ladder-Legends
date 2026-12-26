import 'dart:math';

/// A six-sided die. Tests can subclass it to script the rolls.
class Dice {
  Dice([Random? random]) : _random = random ?? Random();

  final Random _random;

  int roll() => _random.nextInt(6) + 1;
}
