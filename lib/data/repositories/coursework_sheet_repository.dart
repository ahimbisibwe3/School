import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/utils/class_catalogue.dart';
import '../models/coursework_settings.dart';
import '../models/coursework_sheet.dart';
import '../models/student_record.dart';
import '../models/student_status.dart';
import '../models/subject.dart';
import '../services/connectivity_guard.dart';

/// The marking sheets and the marks tutors enter on them.
class CourseworkSheetRepository {
  final FirebaseFirestore _firestore;
  CourseworkSheetRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sheets =>
      _firestore.collection('coursework_sheets');
  CollectionReference<Map<String, dynamic>> get _marks =>
      _firestore.collection('tutor_marks');

  /// What each subject's sheets should hold now: one sheet per subject and
  /// set that has students in that subject's year and semester. A retake set
  /// is listed with every set of the class that teaches the failed subject.
  static List<CourseworkSheet> sheetsFor({
    required List<StudentRecord> students,
    required List<Subject> subjects,
    required CourseworkSettings settings,
  }) {
    final sheets = <CourseworkSheet>[];
    final active = students.where((s) => s.status == StudentStatus.active);
    for (final subject in subjects) {
      final inClass = active.where((s) =>
          s.programType == subject.programType &&
          s.year == subject.year &&
          s.semester == subject.semester);
      final sets = {
        for (final s in inClass)
          if (s.setNumber != null && !isRetakeSet(s.setNumber!)) s.setNumber!,
      };
      for (final set in sets) {
        final roster = [
          for (final s in inClass)
            if (attendsWithSet(s.setNumber, set))
              SheetStudent(s.admissionNumber, s.name),
        ]..sort((a, b) => a.name.compareTo(b.name));
        sheets.add(CourseworkSheet(
          id: CourseworkSheet.idFor(subject.id, set),
          subjectId: subject.id,
          subjectName: subject.name,
          programType: subject.programType.name,
          year: subject.year,
          semester: subject.semester,
          setNumber: set,
          roster: roster,
          components: settings.componentsFor(subject.id),
        ));
      }
    }
    return sheets;
  }

  /// Registrar side: makes the sheets match the students and the settings.
  /// Writes only the sheets that changed. Returns how many it wrote.
  Future<int> syncSheets({
    required List<StudentRecord> students,
    required List<Subject> subjects,
    required CourseworkSettings settings,
    required Set<String> subjectsWithTutor,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 0;
    final wanted = sheetsFor(
      students: students,
      subjects: [
        for (final s in subjects)
          if (subjectsWithTutor.contains(s.id)) s,
      ],
      settings: settings,
    );
    final existing = {
      for (final d in (await _sheets.get()).docs)
        d.id: CourseworkSheet.fromFirestore(d),
    };
    var written = 0;
    var batch = _firestore.batch();
    var inBatch = 0;
    for (final sheet in wanted) {
      final old = existing[sheet.id];
      if (old != null && old.sameContentAs(sheet)) continue;
      batch.set(_sheets.doc(sheet.id), {
        ...sheet.toMap(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      written++;
      if (++inBatch == 400) {
        await batch.commit();
        batch = _firestore.batch();
        inBatch = 0;
      }
    }
    if (inBatch > 0) await batch.commit();
    return written;
  }

  /// Tutor side: the sheets of the subjects this tutor teaches.
  Future<List<CourseworkSheet>> sheetsForSubjects(
      Iterable<String> subjectIds) async {
    final result = <CourseworkSheet>[];
    for (final id in subjectIds) {
      final snap = await _sheets.where('subjectId', isEqualTo: id).get();
      result.addAll(snap.docs.map(CourseworkSheet.fromFirestore));
    }
    result.sort((a, b) => a.title.compareTo(b.title));
    return result;
  }

  /// The marks entered so far on a sheet, by admission number.
  Stream<Map<String, TutorMark>> watchMarks(CourseworkSheet sheet) => _marks
      .where('subjectId', isEqualTo: sheet.subjectId)
      .where('sheet', isEqualTo: sheet.id)
      .snapshots()
      .map((snap) => {
            for (final d in snap.docs)
              d.data()['admissionNumber'] as String: TutorMark.fromMap(d.data()),
          });

  /// Saves the tutor's marks. [submit] hands them to the Registrar; until
  /// then they stay a draft the tutor can change. A student with nothing
  /// entered is skipped.
  Future<void> saveMarks(
    CourseworkSheet sheet,
    Map<String, Map<String, double>> marksByStudent, {
    required bool submit,
    Map<String, TutorMark> existing = const {},
  }) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final batch = _firestore.batch();
    marksByStudent.forEach((admission, marks) {
      if (marks.isEmpty) return;
      batch.set(
        _marks.doc(CourseworkSheet.markId(sheet.subjectId, admission)),
        {
          ...TutorMark(
            admissionNumber: admission,
            subjectId: sheet.subjectId,
            sheet: sheet.id,
            marks: marks,
            status: submit ? MarkStatus.submitted : MarkStatus.draft,
            note: existing[admission]?.note ?? '',
            tutorId: uid,
          ).toMap(),
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    });
    await batch.commit();
  }

  /// Registrar side: everything the tutors entered for one subject, by
  /// admission number.
  Future<Map<String, TutorMark>> marksForSubject(String subjectId) async {
    final snap = await _marks.where('subjectId', isEqualTo: subjectId).get();
    return {
      for (final d in snap.docs)
        d.data()['admissionNumber'] as String: TutorMark.fromMap(d.data()),
    };
  }

  /// The Registrar sends a tutor's marks back with a note; the tutor can then
  /// change and send them again.
  Future<void> sendBack(TutorMark mark, String note) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _marks
        .doc(CourseworkSheet.markId(mark.subjectId, mark.admissionNumber))
        .set({
      ...TutorMark(
        admissionNumber: mark.admissionNumber,
        subjectId: mark.subjectId,
        sheet: mark.sheet,
        marks: mark.marks,
        status: MarkStatus.returned,
        note: note.trim(),
        tutorId: mark.tutorId,
      ).toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Marks the tutor's submission as taken into Coursework. When the
  /// Registrar changed any mark ([final] differs from what the tutor sent),
  /// the tutor's record keeps the corrected marks and an edit is logged with
  /// the before, the after and [reason].
  Future<void> take(
    TutorMark mark,
    Map<String, double> finalMarks,
    String? reason,
  ) async {
    await ConnectivityGuard.requireOnline();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final ref = _marks
        .doc(CourseworkSheet.markId(mark.subjectId, mark.admissionNumber));
    final changed = !_same(mark.marks, finalMarks);
    final batch = _firestore.batch();
    batch.set(ref, {
      ...TutorMark(
        admissionNumber: mark.admissionNumber,
        subjectId: mark.subjectId,
        sheet: mark.sheet,
        marks: finalMarks,
        status: MarkStatus.accepted,
        tutorId: mark.tutorId,
      ).toMap(),
      'updatedBy': uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (changed) {
      batch.set(ref.collection('edits').doc(), {
        'before': mark.marks,
        'after': finalMarks,
        'reason': (reason ?? '').trim(),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  static bool _same(Map<String, double> a, Map<String, double> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  /// Every sheet, for the Registrar's overview.
  Future<List<CourseworkSheet>> allSheets() async {
    final snap = await _sheets.get();
    return snap.docs.map(CourseworkSheet.fromFirestore).toList();
  }

  /// Every mark a tutor has saved, grouped by sheet then admission number.
  Future<Map<String, Map<String, TutorMark>>> allMarksBySheet() async {
    final snap = await _marks.get();
    final out = <String, Map<String, TutorMark>>{};
    for (final d in snap.docs) {
      final mark = TutorMark.fromMap(d.data());
      (out[mark.sheet] ??= {})[mark.admissionNumber] = mark;
    }
    return out;
  }

  /// One sheet's marks, read once (the tutor's class list).
  Future<Map<String, TutorMark>> marksOnce(CourseworkSheet sheet) async {
    final snap = await _marks
        .where('subjectId', isEqualTo: sheet.subjectId)
        .where('sheet', isEqualTo: sheet.id)
        .get();
    return {
      for (final d in snap.docs)
        d.data()['admissionNumber'] as String: TutorMark.fromMap(d.data()),
    };
  }

  /// The corrections the Registrar made to one student's marks, newest first.
  Future<List<MarkEdit>> editsFor(TutorMark mark) async {
    final snap = await _marks
        .doc(CourseworkSheet.markId(mark.subjectId, mark.admissionNumber))
        .collection('edits')
        .get();
    final edits = [
      for (final d in snap.docs)
        MarkEdit(
          before: _doubles(d.data()['before']),
          after: _doubles(d.data()['after']),
          reason: d.data()['reason'] as String? ?? '',
          at: (d.data()['updatedAt'] as Timestamp?)?.toDate(),
          by: d.data()['updatedBy'] as String? ?? '',
        ),
    ]..sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));
    return edits;
  }

  static Map<String, double> _doubles(Object? raw) => {
        if (raw is Map)
          for (final e in raw.entries)
            if (e.value is num) e.key as String: (e.value as num).toDouble(),
      };
}

/// One logged correction.
class MarkEdit {
  final Map<String, double> before;
  final Map<String, double> after;
  final String reason;
  final DateTime? at;
  final String by;
  const MarkEdit({
    required this.before,
    required this.after,
    required this.reason,
    required this.at,
    required this.by,
  });
}
