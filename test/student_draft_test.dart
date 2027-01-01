// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/carried_balance.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_dates.dart';
import 'package:school_app/data/models/circular_issue.dart';
import 'package:school_app/data/models/circular_plan.dart';
import 'package:school_app/data/models/circular_requirement.dart';
import 'package:school_app/data/models/fee_line.dart';
import 'package:school_app/data/models/student_draft.dart';
import 'student_draft_helpers.dart';

void main() {
  test('starts with the usual rows on and the others off, filled from the records', () {
    final d = start();
    final by = {for (final r in d.bio) r.label: r};
    expect(by['Name']!.on, isTrue);
    expect(by['Name']!.value, 'Mary Achieng');
    expect(by['Date of birth']!.on, isFalse);
    expect(by['Date of birth']!.value, '2006-03-14');
    // On but empty: listed to be filled in, never shown while empty.
    expect(by['Parent or guardian']!.on, isTrue);
    expect(d.shownBio.map((r) => r.label), ['Name', 'District']);
  });
  test('the snapshot shows only rows that are on and have a value', () {
    final snap = start().toSnapshot();
    expect(snap['bio'], [
      {'label': 'Name', 'value': 'Mary Achieng'},
      {'label': 'District', 'value': 'Gulu'},
    ]);
    expect(snap['hidden'], isEmpty);
    expect((snap['class'] as Map)['total'], 1280000);
  });
  test('a row can be switched on, edited and added', () {
    var d = start();
    d = d.copyWith(bio: [
      for (final r in d.bio)
        r.label == 'Date of birth' ? r.copyWith(on: true) : r,
      const DraftBioRow(label: 'Religion', value: 'Catholic'),
    ]);
    expect(d.shownBio.map((r) => r.label),
        ['Name', 'District', 'Date of birth', 'Religion']);
  });
  test('editing a fee line changes the total that is frozen', () {
    final d = start();
    final edited = d.copyWith(
      block: CircularClass(
        programType: block.programType,
        year: block.year,
        semester: block.semester,
        label: 'DNE (1:2) - special',
        lines: const [FeeLine(name: 'Tuition', amount: 900000)],
        plan: block.plan,
        requirements: block.requirements,
      ),
    );
    final cls = edited.toSnapshot()['class'] as Map;
    expect(cls['total'], 900000);
    expect(cls['label'], 'DNE (1:2) - special');
  });
  test('a part can be taken out and put back; unknown names are ignored', () {
    var d = start().withSection('plan', on: false).withSection('fees', on: false);
    expect(d.toSnapshot()['hidden'], ['fees', 'plan']);
    d = d.withSection('plan', on: true).withSection('nonsense', on: false);
    expect(d.toSnapshot()['hidden'], ['fees']);
    expect(d.has('plan'), isTrue);
  });
  test('what is wrong is checked only for the parts that stay', () {
    final empty = start().copyWith(
      block: CircularClass(
        programType: block.programType, year: 1, semester: 2,
        label: 'DNE', lines: const [], plan: block.plan,
      ),
    );
    expect(empty.problems, isNotEmpty);
    expect(empty.withSection('fees', on: false).problems, isEmpty);
    expect(start().copyWith(title: ' ').problems, ['Give the circular a title.']);
  });
  test('a given circular reopens as a draft and freezes the same again', () {
    final snap = start().withSection('before', on: false).toSnapshot();
    final back = StudentDraft.fromSnapshot(snap);
    expect(back.removed, {'before'});
    expect(back.toSnapshot()['bio'], snap['bio']);
    expect(back.toSnapshot()['class'], snap['class']);
    expect(back.toSnapshot()['hidden'], ['before']);
  });
  test('is given to the student as a frozen copy', () {
    final issue = CircularIssue.fromDraft(id, 'PN12345', start());
    expect(issue.kind, IssueKind.built);
    expect(issue.classKey, 'diplomaExtensionNursing_Y1S2');
    expect(issue.snapshot!['title'], 'September 2027');
    expect(issue.problems, isEmpty);
  });
}
