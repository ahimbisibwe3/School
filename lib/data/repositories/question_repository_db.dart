part of 'question_repository.dart';

extension QuestionRepositoryDb on QuestionRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  User? get _user => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>> get _all =>
      _db.collection('student_questions');

  Stream<List<StudentQuestion>> _watch(Query<Map<String, dynamic>> query) =>
      query.snapshots().map((snapshot) => [
            for (final d in snapshot.docs)
              StudentQuestion.fromMap(d.id, d.data()),
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  /// The signed-in student's own.
  Stream<List<StudentQuestion>> watchMine(String admissionKey) => _watch(_all
      .where('admissionKey', isEqualTo: admissionKey)
      .where('removed', isEqualTo: false));

  /// A tutor's view of one subject, narrowed to the topics they cover.
  Stream<List<StudentQuestion>> watchForTutor(String subjectId) async* {
    final assignment = await _db
        .collection('tutor_assignments')
        .doc('${_user?.uid}_$subjectId')
        .get();
    final topics = List<String>.from(
        assignment.data()?['topics'] as List<dynamic>? ?? const []);
    var query = _all
        .where('subjectId', isEqualTo: subjectId)
        .where('removed', isEqualTo: false);
    if (topics.isNotEmpty) query = query.where('topic', whereIn: topics);
    yield* _watch(query);
  }

  /// Registrar side and Principal level: the latest, removed ones included.
  Stream<List<StudentQuestion>> watchAll() =>
      _watch(_all.orderBy('createdAt', descending: true).limit(200));

  Future<void> ask(String itemId, String text) async {
    await ConnectivityGuard.requireOnline();
    final http.Response response;
    try {
      response = await http.post(
        Uri.parse('${StorageConfig.baseUrl}/questions'),
        headers: {
          'Authorization': 'Bearer ${await _user?.getIdToken()}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'itemId': itemId, 'text': text}),
      );
    } catch (_) {
      throw const QuestionFailure('Could not reach the school server.');
    }
    if (response.statusCode == 200) return;
    String? message;
    try {
      message = (jsonDecode(response.body) as Map)['error'] as String?;
    } catch (_) {}
    throw QuestionFailure(message ?? 'The question was not sent.');
  }

  Future<void> answer(String id, String text) => _write(() async {
        final uid = _user?.uid;
        final tutor = await _db.collection('tutors').doc(uid).get();
        await _all.doc(id).update({
          'answer': text.trim(),
          'tutorId': uid,
          'tutorName': tutor.data()?['name'],
          'answeredAt': FieldValue.serverTimestamp(),
          'status': 'answered',
        });
      });

  /// Registrar or Principal level: hides it from the student and tutors.
  Future<void> remove(String id) => _write(() => _all.doc(id).update({
        'removed': true,
        'removedBy': _user?.uid,
        'removedAt': FieldValue.serverTimestamp(),
      }));
}
