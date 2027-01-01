import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/drug_stock_item.dart';

DrugStockItem item({int quantity = 30, int reorder = 10, String? expiry}) =>
    DrugStockItem(
      id: 'i',
      name: 'Paracetamol',
      unit: 'tablets',
      quantity: quantity,
      reorderLevel: reorder,
      expiryDate: expiry,
    );

void main() {
  final now = DateTime(2027, 1, 15);

  test('out, low and fine', () {
    expect(item(quantity: 0).isOut, isTrue);
    expect(item(quantity: 0).isLow, isFalse);
    expect(item(quantity: 10).isLow, isTrue);
    expect(item(quantity: 11).isLow, isFalse);
    expect(item(quantity: 3, reorder: 0).isLow, isFalse);
  });

  test('expiry: the last day still counts, then expired', () {
    expect(item(expiry: '2027-01-15').isExpired(now), isFalse);
    expect(item(expiry: '2027-01-14').isExpired(now), isTrue);
    expect(item().isExpired(now), isFalse);
  });

  test('expires soon is within 60 days and not already expired', () {
    expect(item(expiry: '2027-03-16').expiresSoon(now), isTrue);
    expect(item(expiry: '2027-03-17').expiresSoon(now), isFalse);
    expect(item(expiry: '2027-01-01').expiresSoon(now), isFalse);
  });
}
