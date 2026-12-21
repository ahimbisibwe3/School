part of 'student_account_api.dart';

/// The Worker's /classwork endpoints, for tutors, students and the public.
extension ClassworkCalls on StudentAccountApi {
  Future<Map<String, dynamic>> classworkForSubject(String subjectId) =>
      _send('GET', '/classwork/subject/$subjectId');

  Future<Map<String, dynamic>> classworkChange(Map<String, Object> body) =>
      _send('POST', '/classwork', body: body);

  Future<List<Map<String, dynamic>>> myClasswork() async =>
      ((await _send('GET', '/classwork/mine'))['items'] as List)
          .cast<Map<String, dynamic>>();

  Future<List<Map<String, dynamic>>> publicClasswork() async =>
      ((await _send('GET', '/classwork/public', signedIn: false))['items']
              as List)
          .cast<Map<String, dynamic>>();
}
