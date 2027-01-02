import 'package:school_app/data/models/timetable_cell.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a picked subject and row times are saved and read back', () {
    const cell = TimetableCell(text: 'Anatomy', subjectId: 's1');
    expect(TimetableCell.fromMap(cell.toMap()).subjectId, 's1');
    const time = TimetableCell(start: 480, end: 540);
    final back = TimetableCell.fromMap(time.toMap());
    expect((back.start, back.end), (480, 540));
    expect(time.isEmpty, isFalse);
  });

  test('typing over a subject drops it; styling keeps it', () {
    const cell = TimetableCell(text: 'Anatomy', subjectId: 's1');
    expect(cell.copyWith(bold: true).subjectId, 's1');
    expect(cell.copyWith(text: 'Lunch').subjectId, '');
    expect(cell.copyWith(text: '').subjectId, '');
  });
}
