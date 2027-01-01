part of 'content_repository.dart';

extension ContentRepositoryCategoriesUsedBy on ContentRepository {
  /// Categories this tutor has used before, most recent first, no repeats
  /// (ignoring case). Offered next to the suggested ones when uploading.
  Future<List<String>> categoriesUsedBy(String tutorId) async {
    final snap =
        await _content.where('uploadedByTutorId', isEqualTo: tutorId).get();
    final docs = snap.docs.toList()
      ..sort((a, b) {
        final ta = a.data()['uploadedAt'];
        final tb = b.data()['uploadedAt'];
        if (ta is! Timestamp || tb is! Timestamp) return 0;
        return tb.compareTo(ta);
      });
    final seen = <String>{};
    final out = <String>[];
    for (final d in docs) {
      final c = (d.data()['category'] as String?)?.trim();
      if (c == null || c.isEmpty) continue;
      if (seen.add(c.toLowerCase())) out.add(c);
    }
    return out;
  }
}
