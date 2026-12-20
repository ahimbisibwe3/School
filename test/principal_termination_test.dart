import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/principal_termination.dart';
import 'package:configsch_mobile_app/data/models/termination.dart';

void main() {
  const proposal = PrincipalTermination(
    id: 'p1',
    principalUid: 'x',
    replacementName: 'N',
    replacementEmail: 'n@x.com',
    reason: TerminationReason.resigned,
    approvals: ['a', 'b'],
  );

  test('unanimity needs every Director', () {
    expect(proposal.isUnanimous(['a', 'b']), isTrue);
    expect(proposal.isUnanimous(['a', 'b', 'c']), isFalse);
    expect(proposal.approvedBy(['a', 'c']), 1);
    expect(proposal.isUnanimous([]), isFalse);
  });
}
