/// One line of a class's fee table, in whole UGX.
class FeeLine {
  final String name;
  final int amount;

  const FeeLine({required this.name, required this.amount});

  factory FeeLine.fromMap(Map<String, dynamic> map) => FeeLine(
        name: map['name'] as String? ?? '',
        amount: (map['amount'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {'name': name, 'amount': amount};
}
