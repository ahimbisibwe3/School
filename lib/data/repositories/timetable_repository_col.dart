part of 'timetable_repository.dart';

extension TimetableRepositoryCol on TimetableRepository {
  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('timetables');

  String _uid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    return uid;
  }

  /// All, drafts included (Registrar, Principal).
  Future<List<Timetable>> fetchAll({int limit = 100}) async {
    final snap =
        await _col.orderBy('updatedAt', descending: true).limit(limit).get();
    return snap.docs.map(Timetable.fromFirestore).toList();
  }

  /// The newest drafts (not yet published). Registrar and Principal only.
  Future<List<Timetable>> fetchDrafts({int limit = 5}) async {
    final snap = await _col
        .where('status', isEqualTo: 'draft')
        .orderBy('updatedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(Timetable.fromFirestore).toList();
  }

  /// Published timetables listed for the given audiences.
  Future<List<Timetable>> fetchPublished({
    required List<TimetableAudience> audiences,
    int limit = 50,
  }) async {
    final snap = await _col
        .where('status', isEqualTo: 'published')
        .where('audience', whereIn: audiences.map((a) => a.value).toList())
        .orderBy('updatedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(Timetable.fromFirestore).toList();
  }

  Future<Timetable?> get(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return Timetable.fromFirestore(doc);
  }

  /// Creates a new DRAFT from [timetable] and returns its id.
  Future<String> create(Timetable timetable) async {
    await ConnectivityGuard.requireOnline();
    final uid = _uid();
    await const VerificationGate().hold(
      PendingType.timetableCreate,
      target: 'timetable',
      summary: 'New timetable "${timetable.title}"',
      payload: () => {'timetable': timetable.toCreateMap()},
    );
    try {
      final ref = await _col.add({
        ...timetable.toCreateMap(),
        'status': TimetableStatus.draft.name,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
      return ref.id;
    } catch (e) {
      throw _mapError(e);
    }
  }
}
