/// An item in kind a student brings, such as "Surgical gloves, 2 boxes".
class CircularRequirement {
  final String id;
  final String name;
  final String quantity;

  const CircularRequirement({
    required this.id,
    required this.name,
    required this.quantity,
  });

  factory CircularRequirement.fromMap(Map<String, dynamic> map) =>
      CircularRequirement(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? '',
        quantity: map['quantity'] as String? ?? '',
      );

  Map<String, dynamic> toMap() =>
      {'id': id, 'name': name, 'quantity': quantity};
}
