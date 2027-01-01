part of 'notification_api.dart';

/// The Nurse's drug stock. The Worker checks she is the Nurse, writes the
/// stock and its log, and tells the office when something runs out.
extension NotificationApiStock on NotificationApi {
  /// Adds an item ([id] null, with an opening [quantity]) or changes the
  /// details of one. Its quantity changes only through [adjustStock].
  Future<void> saveStockItem({
    String? id,
    required String name,
    required String unit,
    required int reorderLevel,
    String? expiryDate,
    int? quantity,
  }) async {
    await _post('/stock/items', {
      if (id != null) 'id': id,
      'name': name,
      'unit': unit,
      'reorderLevel': reorderLevel,
      if (expiryDate != null) 'expiryDate': expiryDate,
      if (quantity != null) 'quantity': quantity,
    });
  }

  /// Takes stock out (a negative [change]) or adds it. Returns `out` or `low`
  /// when the office was told, else null.
  Future<String?> adjustStock({
    required String itemId,
    required int change,
    required String reason,
  }) async {
    final data = await _post('/stock/adjust', {
      'itemId': itemId,
      'change': change,
      'reason': reason,
    });
    return data['alert'] as String?;
  }
}
