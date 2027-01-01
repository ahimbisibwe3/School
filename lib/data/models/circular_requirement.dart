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

  /// The leading number of a quantity like "3 gloves"; 1 when it has none.
  int get count {
    final n = int.tryParse(RegExp(r'^\s*(\d+)').firstMatch(quantity)?[1] ?? '');
    return n == null || n < 1 ? 1 : n;
  }

  /// What an owed item is listed as: the name, with the unit from a quantity
  /// like "2 boxes" unless the name already says it.
  String get owedName {
    final unit = RegExp(r'^\s*\d+\s*(.*)$').firstMatch(quantity)?[1]?.trim() ?? '';
    return unit.isEmpty || name.toLowerCase().contains(unit.toLowerCase())
        ? name.trim()
        : '${name.trim()} ($unit)';
  }

  /// What makes two names the same item across semesters: letters only, in
  /// lower case, with any "(unit)" dropped and plurals folded ("Reams",
  /// "ream" and "Reams (white moon)" all match).
  static String matchKey(String name) => name
      .toLowerCase()
      .replaceAll(RegExp(r'\(.*?\)'), ' ')
      .split(RegExp(r'[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w.length > 3 && w.endsWith('s') ? w.substring(0, w.length - 1) : w)
      .join(' ');

  /// [matchKey] of this item's name.
  String get key => matchKey(name);

  /// The two kinds of paper a class can ask for. Reams are always one of them.
  static const paperKinds = ['White moon', 'Ruled paper'];

  /// Whether this item is reams, the one item that comes in [paperKinds].
  bool get isReams => key == matchKey('Reams');

  /// The kind chosen for reams, from the name ("Reams (White moon)"); null
  /// when none is chosen yet.
  String? get paperKind {
    if (!isReams) return null;
    final lower = name.toLowerCase();
    for (final kind in paperKinds) {
      if (lower.contains(kind.toLowerCase())) return kind;
    }
    return null;
  }

  /// The name for reams of [kind]: "Reams (White moon)". Matching across
  /// semesters ignores the brackets, so the item stays the same one.
  static String reamsNamed(String kind) => 'Reams ($kind)';

  factory CircularRequirement.fromMap(Map<String, dynamic> map) =>
      CircularRequirement(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? '',
        quantity: map['quantity'] as String? ?? '',
      );

  Map<String, dynamic> toMap() =>
      {'id': id, 'name': name, 'quantity': quantity};
}
