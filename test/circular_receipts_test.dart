// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/circular_receipt.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/student_fee.dart';
import 'package:school_app/screens/bursar/circular/receipt_rows.dart';

import 'circular_fixtures.dart';
import 'circular_receipts_helpers.dart';

void main() {
  const sem = '2027-01';
  test('a record keeps its ticks and rebuilds from its id', () {
    final r = CircularReceipt(semester: sem, paymentNumber: 'AAAA11')
        .with_('r1', true)
        .with_('r2', false);
    expect(r.id, '2027-01_AAAA11');
    final back = CircularReceipt.fromMap(r.id, r.toMap());
    expect(back.semester, sem);
    expect(back.paymentNumber, 'AAAA11');
    expect(back.has('r1'), isTrue);
    expect(back.has('r2'), isFalse);
    expect(back.has('r3'), isFalse);
  });
  test('part of an item is kept as a number; all of it as true', () {
    const gloves =
        CircularRequirement(id: 'g', name: 'Gloves', quantity: '3 gloves');
    final none = CircularReceipt(semester: sem, paymentNumber: 'AAAA11');
    final part = none.withCount(gloves, 2);
    expect(part.brought(gloves), 2);
    expect(part.has('g'), isFalse);
    expect(part.storedItems['g'], 2);
    final full = part.withCount(gloves, 3);
    expect(full.has('g'), isTrue);
    expect(full.storedItems['g'], true);
    expect(CircularReceipt.fromMap(part.id, part.toMap()).brought(gloves), 2);
  });
  test('missing lists the requirements not yet brought', () {
    final r = CircularReceipt(semester: sem, paymentNumber: 'AAAA11')
        .with_('r1', true);
    expect([for (final m in r.missing(januaryRequirements)) m.id], ['r2', 'r3']);
  });
  test('rows use the class a student moves up to, with the newest record', () {
    // DNE (1:2) is the block; a student in 1:1 moves up to it.
    final rows = receiptRows(
      [
        fee('AAAA11', 'Zed', 1, 1),
        fee('BBBB22', 'amy', 1, 2),
        fee('CCCC33', 'Bob', 1, 1),
      ],
      [dneYear1()],
      {
        'AAAA11': CircularReceipt(semester: sem, paymentNumber: 'AAAA11')
            .with_('r1', true)
            .with_('r2', true)
            .with_('r3', true),
      },
    );
    // BBBB22 is in 1:2 itself: the only class that fits is its own, so also in.
    expect([for (final r in rows) r.name], ['amy', 'Bob', 'Zed']);
    expect(rows.last.complete, isTrue);
    expect(rows.first.received, 0);
    expect(rows.first.required.length, 3);
  });
  test('students whose class is not on the circular are left out', () {
    final rows = receiptRows([fee('AAAA11', 'Zed', 2, 1)], [dneYear1()], {});
    expect(rows, isEmpty);
  });
  test('filters by name, code and completeness', () {
    final rows = receiptRows(
      [fee('AAAA11', 'Zed', 1, 1), fee('BBBB22', 'Amy', 1, 1)],
      [dneYear1()],
      {
        'AAAA11': CircularReceipt(semester: sem, paymentNumber: 'AAAA11')
            .with_('r1', true)
            .with_('r2', true)
            .with_('r3', true),
      },
    );
    expect(filterReceiptRows(rows, 'amy', ReceiptFilter.all).length, 1);
    expect(filterReceiptRows(rows, 'aaaa', ReceiptFilter.all).length, 1);
    expect(filterReceiptRows(rows, '', ReceiptFilter.complete).single.name, 'Zed');
    expect(filterReceiptRows(rows, '', ReceiptFilter.missing).single.name, 'Amy');
  });
}
