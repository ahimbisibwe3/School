part of 'uhpab_repository.dart';

extension UhpabRepositoryDoc on UhpabRepository {
  DocumentReference<Map<String, dynamic>> _doc(String studentNumber) => _firestore
      .collection('uhpab_results')
      .doc(StudentNumber.bioKey(studentNumber));

  Stream<UhpabResults> watch(String studentNumber) => _doc(studentNumber)
      .snapshots()
      .map((s) => UhpabResults.fromRecord(s.data()));

  Future<void> saveUnit(String studentNumber, UhpabUnit unit) async {
    await _hold(PendingType.uhpabUnitSave, studentNumber, unit.subjectName, {
      'subjectId': unit.subjectId,
      'unit': unit.toMap(),
    });
    // A saved mark is a draft: taking the subject off `publishedUnits` is
    // allowed to every writer; adding to it is the Registrar's, through
    // Publish results only.
    await _set(
      studentNumber,
      'units',
      unit.subjectId,
      {...unit.toMap(), 'published': false},
      unpublish: unit.subjectId,
    );
  }

  Future<void> deleteUnit(String studentNumber, String subjectId) async {
    await _hold(PendingType.uhpabUnitDelete, studentNumber, subjectId, {
      'subjectId': subjectId,
    });
    await _set(
      studentNumber,
      'units',
      subjectId,
      FieldValue.delete(),
      unpublish: subjectId,
    );
  }

  Future<void> saveDocument(String studentNumber, UhpabDocument document) async {
    await _hold(PendingType.uhpabFileSave, studentNumber, document.title, {
      'id': document.id,
      'document': document.toMap(),
    });
    await _set(studentNumber, 'documents', document.id, document.toMap());
  }

  /// Student numbers' keys the Bursar has allowed.
  Stream<Set<String>> watchAllowed() => _firestore
      .collection('result_clearance')
      .where('allowed', isEqualTo: true)
      .snapshots()
      .map((s) => {for (final d in s.docs) d.id});

  Future<void> setAllowed(String studentNumber, bool allowed) async {
    await UhpabRepository._gate.hold(
      PendingType.resultClearance,
      target: 'result_clearance',
      summary: '${allowed ? 'Allow' : 'Stop'} results viewing for $studentNumber',
      payload: () => {'studentNumber': studentNumber, 'allowed': allowed},
    );
    await _setAllowed(studentNumber, allowed);
  }

  Future<void> _setAllowed(String studentNumber, bool allowed) =>
      _write((uid) {
        return _firestore
            .collection('result_clearance')
            .doc(StudentNumber.bioKey(studentNumber))
            .set({
          'studentNumber': studentNumber,
          'allowed': allowed,
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
}
