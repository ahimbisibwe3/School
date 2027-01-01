part of 'circular_repository.dart';

extension CircularRepositoryCircular on CircularRepository {
  DocumentReference<Map<String, dynamic>> _circular(String semester) =>
      _firestore.collection('circulars').doc(semester);

  /// Newest semester first.
  Stream<List<Circular>> watchAll() =>
      _firestore.collection('circulars').snapshots().map(
            (snap) => snap.docs.map(_parse).toList()
              ..sort((a, b) => b.semester.compareTo(a.semester)),
          );

  /// Null if there is no circular for [semester].
  Stream<Circular?> watchCircular(String semester) => _circular(semester)
      .snapshots()
      .map((doc) => doc.exists ? _parse(doc) : null);

  Stream<List<CircularClass>> watchClasses(String semester) =>
      _circular(semester).collection('classes').snapshots().map(_classes);

  /// Reporting dates by class key.
  Stream<Map<String, CircularDates>> watchDates(String semester) =>
      _circular(semester).collection('dates').snapshots().map(
            (snap) => {
              for (final d in snap.docs) d.id: CircularDates.fromMap(d.data()),
            },
          );

  /// Creates or updates a draft. A published circular is never rewritten.
  Future<void> saveDraft(Circular circular) => _saveDraft(circular);

  Future<void> saveClass(String semester, CircularClass block) =>
      _saveClass(semester, block);

  Future<void> deleteClass(String semester, String classKey) =>
      _deleteClass(semester, classKey);

  /// The Registrar's dates; allowed after publishing, because dates move.
  Future<void> saveDates(
    String semester,
    String classKey,
    CircularDates dates,
  ) =>
      _saveDates(semester, classKey, dates);

  /// Copies the wording and the chosen class blocks (all when [classKeys] is
  /// null) into a new draft. Dates are not copied: they change every semester.
  Future<void> copyFromSemester(
    String from,
    String to, {
    String? title,
    Set<String>? classKeys,
    CircularScope? scope,
    String? target,
  }) =>
      _copyFromSemester(
        from,
        to,
        title: title,
        classKeys: classKeys,
        scope: scope,
        target: target,
      );

  /// Fills the block for [toKey] from the one for [fromKey]; edit the rest.
  Future<void> copyClass(String semester, String fromKey, String toKey) =>
      _copyClass(semester, fromKey, toKey);

  /// Applies each class total to the students' tuition, then locks the draft.
  Future<void> publish(String semester) => _publish(semester);

  /// Balances from before, by payment number, for the circular of [semester].
  Stream<Map<String, CarriedBalance>> watchBalances(String semester) =>
      _watchBalances(semester);

  /// One student's balance. Only while the circular is a draft.
  Future<void> saveBalance(CarriedBalance balance) => saveBalances([balance]);

  /// Many at once, such as the whole list ticked "nothing behind".
  Future<void> saveBalances(List<CarriedBalance> balances) =>
      _saveBalancesGated(balances);

  /// The circulars already given out for [semester], by payment number.
  Stream<Map<String, CircularIssue>> watchIssued(String semester) =>
      _watchIssued(semester);

  /// Gives a student his own circular (built copy or uploaded file). Once
  /// given it is never deleted; use [correct].
  Future<void> issue(CircularIssue issue) => _issue(issue);
}
