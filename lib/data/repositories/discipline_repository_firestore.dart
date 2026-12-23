part of 'discipline_repository.dart';

extension DisciplineRepositoryFirestore on DisciplineRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _cases =>
      _firestore.collection('discipline_cases');

  DocumentReference<Map<String, dynamic>> _visible(String admissionNumber) => _firestore
      .collection('student_discipline')
      .doc(AdmissionNumber.bioKey(admissionNumber));

  /// For a case not yet saved.
  String newId() => _cases.doc().id;

  /// Every case against a student. Staff only.
  Stream<List<DisciplineCase>> watch(String admissionNumber) => _cases
      .where('admissionNumber', isEqualTo: admissionNumber)
      .snapshots()
      .map((found) => DisciplineCase.sorted([
            for (final d in found.docs)
              DisciplineCase.fromMap(d.id, admissionNumber, d.data()),
          ]));

  /// Every case in the school. The Registrar side and Principal level only;
  /// used for counts, never shown by name.
  Stream<List<DisciplineCase>> watchAllCases() => _cases.snapshots().map(
        (found) => DisciplineCase.sorted([
          for (final d in found.docs)
            DisciplineCase.fromMap(
              d.id,
              d.data()['admissionNumber'] as String? ?? '',
              d.data(),
            ),
        ]),
      );

  /// What the student sees.
  Stream<List<DisciplineCase>> watchVisible(String admissionNumber) =>
      _visible(admissionNumber).snapshots().map((snapshot) {
        final cases = snapshot.data()?['cases'] as Map? ?? const {};
        return DisciplineCase.sorted([
          for (final e in cases.entries)
            DisciplineCase.fromMap(e.key as String, admissionNumber, e.value as Map),
        ]);
      });
}
