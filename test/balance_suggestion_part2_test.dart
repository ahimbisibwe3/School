// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/balance_suggestion.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular_issue.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_receipt.dart';
import 'package:school_app/data/models/student_fee.dart';
import 'package:school_app/screens/bursar/circular/balance_rows.dart';
import 'balance_suggestion_helpers.dart';

void main() {
  test('becomes a balance the Bursar can save', () {
    final clear = suggest([fee(1, 1, 0)]).toBalance(now, 'PN12345');
    expect(clear.isClear, isTrue);
    final owing = suggest([fee(1, 1, 300000)],
        earlier: [given(before, [{'id': 'r1', 'name': 'Gloves', 'quantity': '2'}])])
        .toBalance(now, 'PN12345');
    expect(owing.tuitionClear, isFalse);
    expect(owing.tuitionBehind, 300000);
    expect(owing.requirementsClear, isFalse);
  });
}
