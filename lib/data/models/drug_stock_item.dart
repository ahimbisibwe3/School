import 'package:cloud_firestore/cloud_firestore.dart';

/// One drug in the Nurse's stock. Only the Worker writes it.
class DrugStockItem {
  final String id;
  final String name;
  final String unit;
  final int quantity;

  /// A warning goes to the office when the stock falls to this; 0 means only
  /// when it runs out.
  final int reorderLevel;

  /// `yyyy-MM-dd`, or null.
  final String? expiryDate;
  final String updatedByName;
  final DateTime? updatedAt;

  const DrugStockItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.reorderLevel,
    this.expiryDate,
    this.updatedByName = '',
    this.updatedAt,
  });

  bool get isOut => quantity <= 0;
  bool get isLow => !isOut && reorderLevel > 0 && quantity <= reorderLevel;

  DateTime? get expiry =>
      expiryDate == null ? null : DateTime.tryParse(expiryDate!);

  /// Past its date (the last day itself still counts as in date).
  bool isExpired(DateTime now) {
    final e = expiry;
    return e != null && e.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// In date, but not for long: within 60 days.
  bool expiresSoon(DateTime now) {
    final e = expiry;
    if (e == null || isExpired(now)) return false;
    return e.difference(DateTime(now.year, now.month, now.day)).inDays <= 60;
  }

  factory DrugStockItem.fromMap(String id, Map<String, dynamic> data) {
    return DrugStockItem(
      id: id,
      name: data['name'] as String? ?? '',
      unit: data['unit'] as String? ?? '',
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      reorderLevel: (data['reorderLevel'] as num?)?.toInt() ?? 0,
      expiryDate: data['expiryDate'] as String?,
      updatedByName: data['updatedByName'] as String? ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// One line of the stock log: what changed, by whom and why.
class DrugStockLogEntry {
  final String id;
  final String itemName;
  final int change;
  final int quantityAfter;
  final String reason;
  final String byName;
  final DateTime? at;

  const DrugStockLogEntry({
    required this.id,
    required this.itemName,
    required this.change,
    required this.quantityAfter,
    required this.reason,
    required this.byName,
    this.at,
  });

  factory DrugStockLogEntry.fromMap(String id, Map<String, dynamic> data) {
    return DrugStockLogEntry(
      id: id,
      itemName: data['itemName'] as String? ?? '',
      change: (data['change'] as num?)?.toInt() ?? 0,
      quantityAfter: (data['quantityAfter'] as num?)?.toInt() ?? 0,
      reason: data['reason'] as String? ?? '',
      byName: data['byName'] as String? ?? '',
      at: (data['at'] as Timestamp?)?.toDate(),
    );
  }
}
