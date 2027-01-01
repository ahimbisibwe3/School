part of 'question_repository.dart';

extension QuestionRepositoryPhoto on QuestionRepository {
  /// The asker's photo, for the tutor looking at their question.
  Future<Uint8List?> photo(String id) async {
    try {
      final response = await http.get(
        Uri.parse('${StorageConfig.baseUrl}/questions/$id/photo'),
        headers: {'Authorization': 'Bearer ${await _user?.getIdToken()}'},
      );
      return response.statusCode == 200 ? response.bodyBytes : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(Future<void> Function() action) async {
    await ConnectivityGuard.requireOnline();
    try {
      await action();
    } on FirebaseException catch (e) {
      throw QuestionFailure(
        e.code == 'permission-denied'
            ? 'You are not allowed to do that.'
            : 'Could not reach the school server. Please try again.',
      );
    }
  }
}
