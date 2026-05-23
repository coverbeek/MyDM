import 'dart:math';

class DiceRoll {
  final int sides;
  final int count;
  final int modifier;
  final List<int> rolls;
  final DateTime timestamp;

  DiceRoll({
    required this.sides,
    required this.count,
    required this.modifier,
    required this.rolls,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  int get total => rolls.fold(0, (a, b) => a + b) + modifier;

  String get notation {
    final base = '${count}d$sides';
    if (modifier > 0) return '$base+$modifier';
    if (modifier < 0) return '$base$modifier';
    return base;
  }

  String get resultString {
    final dice = rolls.length == 1 ? '${rolls.first}' : '[${rolls.join(', ')}]';
    final mod = modifier > 0
        ? '+$modifier'
        : modifier < 0
            ? '$modifier'
            : '';
    return '$dice$mod = $total';
  }

  String get chatSummary => 'Rolled $notation → $resultString';

  static DiceRoll roll(int sides, int count, int modifier) {
    final rng = Random.secure();
    final rolls = List.generate(count, (_) => rng.nextInt(sides) + 1);
    return DiceRoll(sides: sides, count: count, modifier: modifier, rolls: rolls);
  }
}
