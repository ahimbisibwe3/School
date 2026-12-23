import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/utils/admission_number.dart';
import '../models/intake.dart';
import '../models/student_record.dart';
import '../models/uhpab_attempt.dart';
import '../models/uhpab_registration.dart';
import '../services/connectivity_guard.dart';

/// Groups smaller than this are never shown to the public.
const int kMinPublicGroup = 10;

/// The ways public figures can be broken down.
const Map<String, String> kResultBreakdowns = {
  'school': 'Whole school',
  'set': 'By set',
  'class': 'By class',
  'setClass': 'By set and class',
};

/// One group's percentages. Holds no names and no counts.
typedef ResultFigure = ({
  String kind,
  String label,
  int passed,
  int failed,
  int missed,
});

/// `public_result_stats/{semesterKey}`: readable by anyone.
class PublicResultStatsRepository {
  final _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _stats =>
      _firestore.collection('public_result_stats');

  /// Figures from the published sittings of one semester.
  Future<List<ResultFigure>> compute(String semesterKey) async {
    final snap = await _firestore.collection('students').get();
    final students = [
      for (final d in snap.docs) StudentRecord.fromFirestore(d),
    ];
    final groups = <(String, String), List<int>>{};
    for (var i = 0; i < students.length; i += 25) {
      await Future.wait([
        for (final s in students.skip(i).take(25))
          _add(s, semesterKey, groups),
      ]);
    }
    final kinds = kResultBreakdowns.keys.toList();
    final keys = groups.keys.toList()
      ..sort((a, b) {
        final byKind = kinds.indexOf(a.$1) - kinds.indexOf(b.$1);
        return byKind != 0 ? byKind : a.$2.compareTo(b.$2);
      });
    return [
      for (final key in keys)
        if (_total(groups[key]!) >= kMinPublicGroup)
          (
            kind: key.$1,
            label: key.$2,
            passed: _percent(groups[key]!, 0),
            failed: _percent(groups[key]!, 1),
            missed: _percent(groups[key]!, 2),
          ),
    ];
  }

  static int _total(List<int> n) => n[0] + n[1] + n[2];

  static int _percent(List<int> n, int i) => (n[i] * 100 / _total(n)).round();

  Future<void> _add(
    StudentRecord s,
    String semesterKey,
    Map<(String, String), List<int>> groups,
  ) async {
    final registration = UhpabRegistration.fromRecord((await _firestore
            .collection('uhpab_registration')
            .doc(AdmissionNumber.bioKey(s.admissionNumber))
            .collection('semesters')
            .doc(semesterKey)
            .get())
        .data());
    if (registration == null) return;
    final stored = await _firestore
        .collection('uhpab_attempts')
        .doc(s.personKey)
        .collection('sittings')
        .get();
    final sat = [
      for (final d in stored.docs) UhpabAttempt.fromMap(d.data()),
    ].where((a) =>
        a.published &&
        registration.has(a.subjectId) &&
        registration.isFor(a.sittingYear, a.sittingSemester)).toList();
    if (sat.isEmpty) return;
    // 0 passed every paper, 1 failed one, 2 missed one but failed none.
    final result = sat.any((a) => a.outcome == SittingOutcome.fail)
        ? 1
        : sat.any((a) => a.outcome == SittingOutcome.missed)
            ? 2
            : 0;
    final track =
        kTrackDefinitions[s.programType]?.label ?? s.programType.name;
    final klass = '$track, Year ${registration.sittingYear} '
        'Semester ${registration.sittingSemester}';
    final number = s.setNumber;
    final set = number == null
        ? null
        : '${SetSeries.of(s.programType).label} set ${Intake.formatSet(number)}';
    for (final key in [
      ('school', 'Whole school'),
      ('class', klass),
      if (set != null) ('set', set),
      if (set != null) ('setClass', '$set: $klass'),
    ]) {
      (groups[key] ??= [0, 0, 0])[result]++;
    }
  }

  /// Replaces what the public sees for the semester.
  Future<void> publish(String semesterKey, List<ResultFigure> figures) async {
    await ConnectivityGuard.requireOnline();
    await _stats.doc(semesterKey).set({
      'semesterKey': semesterKey,
      'figures': [
        for (final f in figures)
          {
            'kind': f.kind,
            'label': f.label,
            'passed': f.passed,
            'failed': f.failed,
            'missed': f.missed,
          },
      ],
      'publishedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Every published semester, newest first.
  Stream<List<(String, List<ResultFigure>)>> watchPublished() => _stats
      .orderBy('semesterKey', descending: true)
      .snapshots()
      .map((snap) => [
            for (final d in snap.docs)
              (
                d.id,
                [
                  for (final f in d.data()['figures'] as List)
                    (
                      kind: f['kind'] as String,
                      label: f['label'] as String,
                      passed: (f['passed'] as num).toInt(),
                      failed: (f['failed'] as num).toInt(),
                      missed: (f['missed'] as num).toInt(),
                    ),
                ],
              ),
          ]);
}
