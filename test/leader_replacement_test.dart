import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/leader_replacement.dart';

void main() {
  const proposal = LeaderReplacement(
    id: 'r1',
    leaderUid: 'lead',
    candidateUid: 'a',
    createdBy: 'a',
    approvals: ['a', 'b'],
  );

  test('the old leader is not asked to approve', () {
    expect(proposal.approversIn(['lead', 'a', 'b']), ['a', 'b']);
    expect(proposal.isApproved(['lead', 'a', 'b']), isTrue);
  });

  test('every other Director must approve', () {
    expect(proposal.isApproved(['lead', 'a', 'b', 'c']), isFalse);
    expect(proposal.approvedBy(['lead', 'a', 'b', 'c']), 2);
  });

  test('approvals from removed Directors do not count', () {
    expect(proposal.approvedBy(['lead', 'a']), 1);
    expect(proposal.isApproved(['lead']), isFalse);
  });
}
