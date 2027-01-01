import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/coursework_settings.dart';
import 'package:school_app/data/models/coursework_sheet.dart';

void main() {
  const sheet = CourseworkSheet(
    id: 's_34',
    subjectId: 's',
    subjectName: 'Anatomy',
    programType: 'certificateNursing',
    year: 1,
    semester: 1,
    setNumber: 34,
    roster: [
      SheetStudent('A/1', 'A'),
      SheetStudent('A/2', 'B'),
      SheetStudent('A/3', 'C'),
      SheetStudent('A/4', 'D'),
    ],
    components: [CourseworkComponent('c', 'C', 100)],
  );

  TutorMark m(String n, MarkStatus s) => TutorMark(
        admissionNumber: n,
        subjectId: 's',
        sheet: 's_34',
        marks: const {'c': 50},
        status: s,
      );

  test('progress counts each status and what waits on the tutor', () {
    final p = MarkProgress.of(sheet, {
      'A/1': m('A/1', MarkStatus.submitted),
      'A/2': m('A/2', MarkStatus.accepted),
      'A/3': m('A/3', MarkStatus.returned),
    });
    expect(p.total, 4);
    expect(p.waitingOnTutor, 2);
    expect(p.tutorDone, isFalse);
    expect(p.line, '2 of 4 sent · 1 sent back · 1 taken');
  });

  test('a sheet is done for the tutor once everyone is sent', () {
    final p = MarkProgress.of(sheet, {
      for (final n in ['A/1', 'A/2', 'A/3', 'A/4']) n: m(n, MarkStatus.submitted),
    });
    expect(p.tutorDone, isTrue);
  });

  test('marks for students not on the sheet are ignored', () {
    final p = MarkProgress.of(sheet, {'Z/9': m('Z/9', MarkStatus.submitted)});
    expect(p.submitted, 0);
    expect(p.line, '0 of 4 sent');
  });
}
