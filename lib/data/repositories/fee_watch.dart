part of 'fee_repository.dart';

extension FeeWatch on FeeRepository {
  /// All semesters of one student (by payment code), oldest first.
  Stream<List<StudentFee>> watchForNumber(String paymentNumber) => _fees
      .where('paymentNumber', isEqualTo: paymentNumber)
      .snapshots()
      .map((snap) => snap.docs.map(StudentFee.fromFirestore).toList()
        ..sort((a, b) => a.year != b.year
            ? a.year.compareTo(b.year)
            : a.semester.compareTo(b.semester)));

  Stream<List<StudentFee>> watchAll() => _fees.snapshots().map(
        (snap) => snap.docs.map(StudentFee.fromFirestore).toList()
          ..sort((a, b) {
            final byName =
                a.name.toLowerCase().compareTo(b.name.toLowerCase());
            return byName != 0 ? byName : b.id.compareTo(a.id);
          }),
      );

  /// The fee records of students still on the books: [watchAll] without the
  /// records of a student whose course was terminated (archived and not moved
  /// to a new number). Those records stay, for the Archive and the history,
  /// but a list, a count or a reminder run does not include them. A student
  /// archived because they moved to a new number is not hidden.
  Stream<List<StudentFee>> watchAllCurrent() {
    late StreamController<List<StudentFee>> controller;
    StreamSubscription<List<StudentFee>>? feeSub;
    StreamSubscription<Set<String>>? goneSub;
    List<StudentFee>? fees;
    Set<String>? gone;
    void emit() {
      if (fees == null || gone == null) return;
      controller.add(FeeRepository.withoutLeft(fees!, gone!));
    }

    controller = StreamController<List<StudentFee>>(
      onListen: () {
        feeSub = watchAll().listen((v) {
          fees = v;
          emit();
        }, onError: controller.addError);
        goneSub = _watchLeftNumbers().listen((v) {
          gone = v;
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await feeSub?.cancel();
        await goneSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Null if the record does not exist.
  Stream<StudentFee?> watch(String feeId) => _fees.doc(feeId).snapshots().map(
        (doc) => doc.exists ? StudentFee.fromFirestore(doc) : null,
      );

  Stream<List<FeePayment>> watchPayments(String feeId) => _fees
      .doc(feeId)
      .collection('payments')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(FeePayment.fromFirestore).toList());

  /// Newest first.
  Stream<List<TuitionChange>> watchTuitionChanges(String feeId) => _fees
      .doc(feeId)
      .collection('tuition_changes')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(TuitionChange.fromFirestore).toList());
}
