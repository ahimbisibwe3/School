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
enum DirectoryViewer { bursar, registrar, principal }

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

  Stream<List<StudentEntry>> watch(DirectoryViewer viewer) {
    final seesFees = viewer != DirectoryViewer.registrar;
    return _combine<List<StudentEntry>>(
      [
        _students.watchAllStudents(),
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
