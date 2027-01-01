import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/academic_structure.dart';
import '../../core/utils/admission_number.dart';
import '../models/intake.dart';
import '../models/student_record.dart';
import '../models/uhpab_attempt.dart';
import '../models/uhpab_registration.dart';
import '../services/connectivity_guard.dart';
import 'uhpab_publish_repository.dart';

part 'public_result_stats_repository_more.dart';
part 'public_result_stats_repository_compute.dart';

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

/// `public_result_stats/{semesterKey}`: readable by anyone. The same figures
/// can instead go to staff only.
class PublicResultStatsRepository {
  final _firestore = FirebaseFirestore.instance;

  static int _total(List<int> n) => n[0] + n[1] + n[2];

  static int _percent(List<int> n, int i) => (n[i] * 100 / _total(n)).round();

  /// Every published semester, newest first.
  Stream<List<(String, List<ResultFigure>)>> watchPublished() =>
      _read(_stats.orderBy('semesterKey', descending: true));

  /// The staff-only semesters, newest first. [limit] keeps a feed short.
  Stream<List<(String, List<ResultFigure>)>> watchStaffPublished({
    int? limit,
  }) {
    final query = _staffStats.orderBy('semesterKey', descending: true);
    return _read(limit == null ? query : query.limit(limit));
  }

  Stream<List<(String, List<ResultFigure>)>> _read(
    Query<Map<String, dynamic>> query,
  ) =>
      query.snapshots().map((snap) => [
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
