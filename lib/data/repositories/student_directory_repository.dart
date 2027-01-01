import 'dart:async';
import '../models/student_contact.dart';
import '../models/student_entry.dart';
import '../models/student_fee.dart';
import '../models/student_record.dart';
import 'fee_repository.dart';
import 'student_contact_repository.dart';
import 'student_repository.dart';

/// Who is looking. The Registrar cannot read tuition, so gets the status
/// summary instead of fee records; the Bursar and the Principal get the fees
/// (the Principal's screens are read only).
///
/// [principalList] is the Principal's Students list: the status summary like
/// the Registrar's, because the list shows only a tuition status. The fee
/// records of one student load in that student's Tuition tab.
enum DirectoryViewer { bursar, registrar, principal, principalList }

/// Every student, joined with fees (or fee status), parents and contacts.
class StudentDirectoryRepository {
  final StudentRepository _students;
  final FeeRepository _fees;
  final StudentContactRepository _contacts;

  StudentDirectoryRepository({
    StudentRepository? students,
    FeeRepository? fees,
    StudentContactRepository? contacts,
  })  : _students = students ?? StudentRepository(),
        _fees = fees ?? FeeRepository(),
        _contacts = contacts ?? StudentContactRepository();

  /// [includeArchived] false leaves the archive unread. The Bursar's own
  /// screen keeps it, because a fee record there joins its student record.
  Stream<List<StudentEntry>> watch(
    DirectoryViewer viewer, {
    bool includeArchived = true,
  }) {
    final seesFees =
        viewer == DirectoryViewer.bursar || viewer == DirectoryViewer.principal;
    return _combine<List<StudentEntry>>(
      [
        includeArchived
            ? _students.watchIncludingArchived()
            : _students.watchExceptArchived(),
        seesFees
            ? _fees.watchAll()
            : Stream<List<StudentFee>>.value(const []),
        _contacts.watchAll(),
        seesFees
            ? Stream<Map<String, FeeSummary>>.value(const {})
            : _fees.watchStatusSummaries(),
      ],
      (v) => StudentEntry.build(
        students: v[0] as List<StudentRecord>,
        fees: v[1] as List<StudentFee>,
        contacts: v[2] as Map<String, StudentContact>,
        feeStatuses: v[3] as Map<String, FeeSummary>,
      ),
    );
  }

  /// Emits once every source has emitted, then again on each change. Errors
  /// pass through; cancelling stops every source.
  static Stream<R> _combine<R>(
    List<Stream<Object?>> sources,
    R Function(List<Object?>) build,
  ) {
    late StreamController<R> controller;
    final subs = <StreamSubscription<Object?>>[];
    final values = List<Object?>.filled(sources.length, null);
    final ready = List<bool>.filled(sources.length, false);

    controller = StreamController<R>(
      onListen: () {
        for (var i = 0; i < sources.length; i++) {
          subs.add(sources[i].listen(
            (value) {
              values[i] = value;
              ready[i] = true;
              if (ready.every((r) => r)) controller.add(build(values));
            },
            onError: controller.addError,
          ));
        }
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }
}
