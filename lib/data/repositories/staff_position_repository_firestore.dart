part of 'staff_position_repository.dart';

extension StaffPositionRepositoryFirestore on StaffPositionRepository {
  // Lazy, so construction doesn't touch Firebase.
  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _positions =>
      _firestore.collection('staff_positions');

  /// Built-ins plus custom. Never throws, so sign-in stays possible.
  Future<List<StaffPosition>> fetchSelectable() async {
    var custom = <StaffPosition>[];
    try {
      custom = await fetchCustomPositions();
    } catch (_) {
      // Fall through with no custom positions.
    }
    return [...StaffPosition.defaults, ...custom];
  }

  /// Custom positions only, A to Z.
  Future<List<StaffPosition>> fetchCustomPositions() async {
    final snap = await _positions.get();
    return _sorted(snap.docs.map(StaffPosition.fromFirestore));
  }

  Stream<List<StaffPosition>> watchCustomPositions() {
    return _positions.snapshots().map(
          (snap) => _sorted(snap.docs.map(StaffPosition.fromFirestore)),
        );
  }

  List<StaffPosition> _sorted(Iterable<StaffPosition> positions) {
    final list = positions.toList();
    list.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    return list;
  }

  /// Refused while anyone holds it.
  Future<void> removePosition(String id, String title) async {
    await ConnectivityGuard.requireOnline();
    await const VerificationGate().holdLazy(
      PendingType.positionRemove,
      target: id,
      summary: () async => 'Remove the position "$title"',
      payload: () => {'id': id, 'title': title},
    );
    try {
      final inUse = await _staffInPosition(title);
      if (inUse > 0) {
        throw StaffManagementFailure(
          '$inUse staff account${inUse == 1 ? ' still uses' : 's still use'} '
          '"$title". Change their position first.',
        );
      }
      await _positions.doc(id).delete();
    } catch (e) {
      throw _mapError(e);
    }
  }

  /// How many custom-position staff accounts hold [title] (ignoring case).
  Future<int> _staffInPosition(String title) async {
    final lower = title.trim().toLowerCase();
    final snap = await _firestore
        .collection('staff')
        .where('role', isEqualTo: 'staffMember')
        .get();
    return snap.docs
        .where(
          (d) =>
              ((d.data()['position'] as String?) ?? '').trim().toLowerCase() ==
              lower,
        )
        .length;
  }
}
