part of 'carried_balance.dart';

/// An item a student still owes from before, with how many.
class BalanceItem {
  final String name;
  final int quantity;

  const BalanceItem({required this.name, required this.quantity});

  factory BalanceItem.fromMap(Map<String, dynamic> map) => BalanceItem(
        name: map['name'] as String? ?? '',
        quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {'name': name, 'quantity': quantity};
}
