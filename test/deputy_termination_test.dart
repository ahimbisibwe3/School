import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/deputy_termination.dart';
import 'package:configsch_mobile_app/data/models/termination.dart';

void main() {
  const proposal = DeputyTermination(
    id: 'd1',
    deputyUid: 'x',
    reason: TerminationReason.resigned,
    approvals: ['a', 'b'],
  );

  test('unanimity needs every Director', () {
    expect(proposal.isUnanimous(['a', 'b']), isTrue);
    expect(proposal.isUnanimous(['a', 'b', 'c']), isFalse);
    expect(proposal.approvedBy(['a', 'c']), 1);
    expect(proposal.isUnanimous([]), isFalse);
  });

  test('a stored proposal reads back without a replacement', () {
    final p = DeputyTermination.fromMap('d2', {
      'deputyUid': 'x',
      'reason': 'dismissed',
      'note': 'Left the school',
      'approvals': ['a'],
    });
    expect(p.reason, TerminationReason.dismissed);
    expect(p.note, 'Left the school');
    expect(p.approvals, ['a']);
  });
}
