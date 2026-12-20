import 'circular_requirement.dart';

/// Which requirements one student has brought for the circular of [semester].
/// Stored as `circular_receipts/YYYY-MM_PAYMENTCODE`; the id carries the
/// semester and payment code, so the record holds only the ticks.
class CircularReceipt {
  final String semester;
  final String paymentNumber;

  /// Requirement id to "brought".
  final Map<String, bool> items;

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
          e.key as String: e.value == true,
      },
    );
  }

  Map<String, dynamic> toMap() => {'items': items};

  bool has(String requirementId) => items[requirementId] ?? false;

  /// The same record with one requirement ticked or unticked.
  CircularReceipt with_(String requirementId, bool brought) => CircularReceipt(
        semester: semester,
        paymentNumber: paymentNumber,
        items: {...items, requirementId: brought},
      );

  List<CircularRequirement> missing(List<CircularRequirement> required) =>
      [for (final r in required) if (!has(r.id)) r];
}
