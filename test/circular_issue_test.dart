import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/circular_issue.dart';

const cid = '20270105-0900-class-DNE-Y1';

IssuedFile file(String name, {int size = 1000}) => IssuedFile(
      name: name,
      key: IssuedFile.keyFor(cid, 'PN12345', name),
      contentType: 'application/pdf',
      size: size,
    );

CircularIssue uploaded(IssuedFile f) =>
    CircularIssue.uploaded(cid, 'PN12345', 'diplomaExtensionNursing_Y1S2', f);

void main() {
  test('an uploaded circular is valid', () {
    expect(uploaded(file('circular.pdf')).problems, isEmpty);
    expect(uploaded(file('typed in word.docx')).problems, isEmpty);
  });

  test('wrong type, empty, too large or misplaced files are refused', () {
    expect(uploaded(file('virus.exe')).problems.length, 1);
    expect(uploaded(file('a.pdf', size: 0)).problems.length, 1);
    expect(uploaded(file('a.pdf', size: 96 * 1024 * 1024)).problems.length, 1);
    final wrongKey = IssuedFile(
      name: 'a.pdf', key: 'circulars/2027-01/OTHER123/a.pdf',
      contentType: 'application/pdf', size: 10,
    );
    expect(uploaded(wrongKey).problems.length, 1);
  });

  test('a built circular needs its snapshot; ids are circular id_code', () {
    const empty = CircularIssue(
      semester: cid, paymentNumber: 'PN12345',
      kind: IssueKind.built, classKey: 'k',
    );
    expect(empty.problems.length, 1);
    expect(empty.id, '${cid}_PN12345');
  });

  test('a correction keeps the original and logs who, when and why', () {
    final first = uploaded(file('v1.pdf'));
    final next = uploaded(file('v2.pdf'));
    final fixed = first.correctedWith(
      next, reason: ' wrong tuition ', by: 'bursar1',
      at: DateTime.utc(2027, 1, 5, 9),
    );
    expect(fixed.file!.name, 'v2.pdf');
    expect(fixed.corrections.single.reason, 'wrong tuition');
    expect((fixed.corrections.single.previous['file'] as Map)['name'], 'v1.pdf');
    expect(fixed.corrections.single.at, '2027-01-05T09:00:00.000Z');
    expect(fixed.isCorrected, isTrue);
    expect(first.isCorrected, isFalse);
  });

  test('round trip keeps the log; too many corrections are refused', () {
    var issue = uploaded(file('v0.pdf'));
    for (var i = 1; i <= 11; i++) {
      issue = issue.correctedWith(
        uploaded(file('v$i.pdf')), reason: 'fix $i', by: 'b',
        at: DateTime.utc(2027, 1, i),
      );
    }
    expect(issue.problems.length, 1);
    final back = CircularIssue.fromMap(issue.toMap());
    expect(back.corrections.length, 11);
    expect(back.toMap(), issue.toMap());
  });
}
