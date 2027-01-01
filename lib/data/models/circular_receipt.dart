import 'circular_requirement.dart';

/// Which requirements one student has brought for the circular of [semester].
/// Stored as `circular_receipts/YYYY-MM_PAYMENTCODE`; the id carries the
/// semester and payment code, so the record holds only the ticks.
class CircularReceipt {
  final String semester;
  final String paymentNumber;

  /// The value in [items] when all of an item is brought or paid.
  static const all = -1;

  /// Requirement id to how many were brought or paid for, or [all].
  final Map<String, int> items;

  const CircularReceipt({
    required this.semester,
    required this.paymentNumber,
    this.items = const {},
  });

  static String idFor(String semester, String paymentNumber) =>
      '${semester}_$paymentNumber';

  String get id => idFor(semester, paymentNumber);

  factory CircularReceipt.fromMap(String id, Map<String, dynamic> map) {
    final cut = id.indexOf('_');
    return CircularReceipt(
      semester: cut < 0 ? id : id.substring(0, cut),
      paymentNumber: cut < 0 ? '' : id.substring(cut + 1),
      items: {
        for (final e in (map['items'] as Map? ?? const {}).entries)
          e.key as String: _stored(e.value),
      },
    );
  }

  /// `true` is all of it, a number is part of it.
  static int _stored(Object? value) =>
      value == true ? all : (value is num && value > 0 ? value.toInt() : 0);

  Map<String, dynamic> toMap() => {'items': storedItems};

  /// [items] as saved and sent for approval.
  Map<String, Object> get storedItems => {
        for (final e in items.entries)
          e.key: e.value == all
              ? true
              : e.value == 0
                  ? false
                  : e.value,
      };

  /// All of it is in.
  bool has(String requirementId) => items[requirementId] == all;

  /// How many of [requirement] are in.
  int brought(CircularRequirement requirement) {
    final n = items[requirement.id] ?? 0;
    return n == all || n > requirement.count ? requirement.count : n;
  }

  /// The same record with one requirement ticked or unticked.
  CircularReceipt with_(String requirementId, bool brought) =>
      _set(requirementId, brought ? all : 0);

  /// The same record with [count] of [requirement] in.
  CircularReceipt withCount(CircularRequirement requirement, int count) => _set(
        requirement.id,
        count >= requirement.count ? all : (count < 0 ? 0 : count),
      );

  CircularReceipt _set(String requirementId, int value) => CircularReceipt(
        semester: semester,
        paymentNumber: paymentNumber,
        items: {...items, requirementId: value},
      );

  List<CircularRequirement> missing(List<CircularRequirement> required) =>
      [for (final r in required) if (!has(r.id)) r];
}
