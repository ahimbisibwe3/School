import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/errors/app_failure.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';
import 'package:school_app/data/repositories/student_link_repository.dart';
import 'package:school_app/data/repositories/student_repository.dart';
import 'package:school_app/data/services/student_account_api.dart';
import 'package:school_app/providers/student_provider.dart';

// The student's steps: sign in, link with the activation code. There is no
// PIN. Every server call is faked.

class _FakeApi implements StudentAccountApi {
  StudentAccountStatus status0 = const StudentAccountStatus(linked: false);
  Object? statusError;
  final calls = <String>[];

  @override
  Future<StudentAccountStatus> status() async {
    calls.add('status');
    if (statusError != null) throw statusError!;
    return status0;
  }

  @override
  Future<void> endSession() async => calls.add('endSession');

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLinks implements StudentLinkRepository {
  StudentLink? link = const StudentLink(
    studentId: 's1',
    admissionNumber: 'ADM-JULY26-DNE-024',
    admissionKey: 'N_ADM-JULY26-DNE-024',
  );

  @override
  Future<StudentLink?> getOwn(String uid, {bool cacheFirst = false}) async =>
      link;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStudents implements StudentRepository {
  StudentStatus status = StudentStatus.active;
  bool missing = false;

  /// The rules refuse the record: the student's course was terminated.
  bool blocked = false;

  @override
  Future<StudentRecord?> findForSession(String number) async {
    if (blocked) throw const StudentBlockedFailure();
    return findByAdmissionNumber(number);
  }

  @override
  Future<StudentRecord?> findByAdmissionNumber(String number) async => missing
      ? null
      : StudentRecord(
          id: 's1',
          admissionNumber: number,
          name: 'Mary Anne Banda',
          programType: ProgramType.certificateNursing,
          year: 1,
          semester: 1,
          status: status,
          admittedAt: DateTime(2026, 7, 6),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Rig {
  final api = _FakeApi();
  final links = _FakeLinks();
  final students = _FakeStudents();
  bool verified = false;
  int tokenRefreshes = 0;
  late final StudentProvider provider = StudentProvider(
    api: api,
    links: links,
    repository: students,
    refreshToken: () async => tokenRefreshes++,
    refreshEmailVerified: () async => verified,
    sendVerification: () async {},
  );

  void signIn({bool emailVerified = true}) => provider.syncAccount(
    uid: 'uid-1',
    isStudentAccount: true,
    emailVerified: emailVerified,
  );
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'not signed in as a student: signed out, and nothing is asked',
    () async {
      final rig = _Rig();
      rig.provider.syncAccount(uid: null, isStudentAccount: false);
      expect(rig.provider.stage, StudentStage.signedOut);
      expect(rig.provider.isRestoring, isFalse);
      expect(rig.api.calls, isEmpty);
    },
  );

  test('an unlinked account sees Welcome and no student data', () async {
    final rig = _Rig();
    rig.signIn();
    await _settle();
    expect(rig.provider.stage, StudentStage.welcome);
    expect(rig.provider.currentStudent, isNull);
    expect(rig.provider.isUsableSession, isFalse);
  });

  test('an email that is not verified waits at the verify step', () async {
    final rig = _Rig();
    rig.signIn(emailVerified: false);
    await _settle();
    expect(rig.provider.stage, StudentStage.verifyEmail);
    expect(rig.api.calls, isEmpty);

    rig.verified = true;
    expect(await rig.provider.checkEmailVerified(), isTrue);
    await _settle();
    expect(rig.provider.stage, StudentStage.welcome);
  });

  test('a linked account opens the dashboard with no PIN at all', () async {
    final rig = _Rig()..api.status0 = const StudentAccountStatus(linked: true);
    rig.signIn();
    await _settle();
    expect(rig.provider.stage, StudentStage.active);
    expect(rig.provider.isUsableSession, isTrue);
    expect(rig.provider.currentStudent?.admissionNumber, 'ADM-JULY26-DNE-024');
  });

  test('a student who is terminated while the app is open reaches the blocked screen', () async {
    final rig = _Rig()..api.status0 = const StudentAccountStatus(linked: true);
    rig.signIn();
    await _settle();
    expect(rig.provider.isUsableSession, isTrue);
    // Nothing changes while the account is still allowed, or while offline.
    await rig.provider.recheckAccess();
    expect(rig.provider.stage, StudentStage.active);
    // The course is terminated: the next check blocks them at once.
    rig.students.blocked = true;
    await rig.provider.recheckAccess();
    expect(rig.provider.stage, StudentStage.blocked);
    expect(rig.provider.currentStudent, isNull);
    expect(rig.provider.isUsableSession, isFalse);
  });

  test('a terminated student sees Account blocked and no student data', () async {
    final rig = _Rig()
      ..api.status0 = const StudentAccountStatus(linked: true)
      ..students.blocked = true;
    rig.signIn();
    await _settle();
    expect(rig.provider.stage, StudentStage.blocked);
    expect(rig.provider.currentStudent, isNull);
    expect(rig.provider.isUsableSession, isFalse);
  });

  test('a badly formed number never reaches the server', () async {
    final rig = _Rig();
    rig.signIn();
    await _settle();
    rig.provider.startClaim();
    await rig.provider.submitLink(
      admissionNumber: ' ',
      fullNames: 'Mary Anne Banda',
      code: 'ABCD2345',
    );
    expect(rig.api.calls, ['status']);
    expect(rig.provider.lastError, isNotNull);
    expect(rig.provider.stage, StudentStage.claim);
  });

  test(
    'an account the Registrar unlinked or reset goes back to Welcome',
    () async {
      final rig = _Rig()
        ..links.link = null
        ..api.status0 = const StudentAccountStatus(linked: true);
      rig.signIn();
      await _settle();
      expect(rig.provider.stage, StudentStage.welcome);
    },
  );

  test('a suspended student is signed in but not usable', () async {
    final rig = _Rig()
      ..students.status = StudentStatus.suspended
      ..api.status0 = const StudentAccountStatus(linked: true);
    rig.signIn();
    await _settle();
    expect(rig.provider.stage, StudentStage.active);
    expect(rig.provider.currentStudent, isNotNull);
    expect(rig.provider.isUsableSession, isFalse);
  });

  test('offline with a link saved on the phone opens what is saved', () async {
    final rig = _Rig()
      ..api.statusError = const StudentAccountFailure('offline', 0);
    rig.signIn();
    await _settle();
    expect(rig.provider.stage, StudentStage.active);
  });

  test(
    'offline with nothing saved shows a retry, never student data',
    () async {
      final rig = _Rig()
        ..links.link = null
        ..api.statusError = const StudentAccountFailure('offline', 0);
      rig.signIn();
      await _settle();
      expect(rig.provider.stage, StudentStage.error);
      expect(rig.provider.currentStudent, isNull);
    },
  );

  test('signing out of the account clears the student and the steps', () async {
    final rig = _Rig()
      ..api.status0 = const StudentAccountStatus(linked: true);
    rig.signIn();
    await _settle();
    expect(rig.provider.isUsableSession, isTrue);

    rig.provider.syncAccount(uid: null, isStudentAccount: false);
    expect(rig.provider.stage, StudentStage.signedOut);
    expect(rig.provider.currentStudent, isNull);
  });
}
