part of 'student_bio_repository.dart';

extension StudentBioRepositoryDoc on StudentBioRepository {
  /// [key]: bioKey or payment code.
  DocumentReference<Map<String, dynamic>> _doc(String key) =>
      _firestore.collection('student_bio').doc(key);

  /// The Registrar's official photo, printed on documents. Null when there is
  /// none or this account may not read bio data.
  Future<Uint8List?> officialPhoto(String key) async {
    try {
      final photo = (await _doc(key).get()).data()?['officialPhoto'];
      return photo is Blob ? photo.bytes : null;
    } on FirebaseException {
      return null;
    }
  }

  /// For the admission step, which has just saved the bio data: sets the photo
  /// on that record. The bio screen saves its photo with the form instead.
  Future<void> saveOfficialPhoto(String key, Uint8List photo) async {
    await ConnectivityGuard.requireOnline();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const UnauthorizedActionFailure('Please sign in again.');
    }
    try {
      await _doc(key).update({
        'officialPhoto': Blob(photo),
        'updatedBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      throw const FeeFailure('Could not save the photo. Check your connection.');
    }
  }
}
