part of 'uhpab_repository.dart';

extension UhpabRepositoryDoc on UhpabRepository {
  DocumentReference<Map<String, dynamic>> _doc(String admissionNumber) => _firestore
      .collection('uhpab_results')
      .doc(AdmissionNumber.bioKey(admissionNumber));

  Stream<UhpabResults> watch(String admissionNumber) => _doc(admissionNumber)
      .snapshots()
      .map((s) => UhpabResults.fromRecord(s.data()));

  Future<void> saveUnit(String admissionNumber, UhpabUnit unit) async {
    await _hold(PendingType.uhpabUnitSave, admissionNumber, unit.subjectName, {
      'subjectId': unit.subjectId,
      'unit': unit.toMap(),
    });
    // A saved mark is a draft: taking the subject off `publishedUnits` is
    // allowed to every writer; adding to it is the Registrar's, through
    // Publish results only.
    await _set(
      admissionNumber,
      'units',
      unit.subjectId,
      {...unit.toMap(), 'published': false},
      unpublish: unit.subjectId,
    );
  }

  Future<void> deleteUnit(String admissionNumber, String subjectId) async {
    await _hold(PendingType.uhpabUnitDelete, admissionNumber, subjectId, {
      'subjectId': subjectId,
    });
    await _set(
      admissionNumber,
      'units',
      subjectId,
      FieldValue.delete(),
      unpublish: subjectId,
    );
  }

  Future<void> saveDocument(String admissionNumber, UhpabDocument document) async {
    await _hold(PendingType.uhpabFileSave, admissionNumber, document.title, {
      'id': document.id,
      'document': document.toMap(),
    });
    await _set(admissionNumber, 'documents', document.id, document.toMap());
  }

  /// Admission numbers' keys the Bursar has allowed.
  Stream<Set<String>> watchAllowed() => _firestore
      .collection('result_clearance')
      .where('allowed', isEqualTo: true)
      .snapshots()
      .map((s) => {for (final d in s.docs) d.id});

  Future<void> setAllowed(String admissionNumber, bool allowed) async {
    await UhpabRepository._gate.hold(
      PendingType.resultClearance,
      target: 'result_clearance',
      summary: '${allowed ? 'Allow' : 'Stop'} results viewing for $admissionNumber',
      payload: () => {'admissionNumber': admissionNumber, 'allowed': allowed},
    );
    await _setAllowed(admissionNumber, allowed);
  }

  Future<void> _setAllowed(String admissionNumber, bool allowed) =>
      _write((uid) {
        return _firestore
            .collection('result_clearance')
            .doc(AdmissionNumber.bioKey(admissionNumber))
            .set({
          'admissionNumber': admissionNumber,
          'allowed': allowed,
          'updatedBy': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
}
