class DiceRoll {
  static const List<int> allowedDice = [2, 4, 6, 8, 10, 12, 20];

  final String rollerUsername;
  final int sides;
  final int count;
  final int modifier;
  final List<int> rolls;
  final int total;
  final String? label;
  final bool secret;
  final DateTime timestamp;

  const DiceRoll({
    required this.rollerUsername,
    required this.sides,
    required this.count,
    required this.modifier,
    required this.rolls,
    required this.total,
    this.label,
    required this.secret,
    required this.timestamp,
  });

  String get notation {
    final modStr = modifier == 0
        ? ''
        : (modifier > 0 ? '+$modifier' : '$modifier');
    return '${count}d$sides$modStr';
  }

  bool get isNat20 => sides == 20 && count == 1 && rolls.isNotEmpty && rolls.first == 20;
  bool get isNat1 => sides == 20 && count == 1 && rolls.isNotEmpty && rolls.first == 1;

  factory DiceRoll.fromJson(Map<String, dynamic> json) {
    return DiceRoll(
      rollerUsername: (json['rollerUsername'] ?? 'Ismeretlen').toString(),
      sides: (json['sides'] as num).toInt(),
      count: (json['count'] as num).toInt(),
      modifier: (json['modifier'] as num?)?.toInt() ?? 0,
      rolls: (json['rolls'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
      total: (json['total'] as num).toInt(),
      label: json['label']?.toString(),
      secret: json['secret'] == true,
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}