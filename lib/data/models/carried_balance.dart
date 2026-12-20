/// An item a student still owes from before, with how many.
class BalanceItem {
  final String name;
  final int quantity;

  const BalanceItem({required this.name, required this.quantity});

  factory BalanceItem.fromMap(Map<String, dynamic> map) => BalanceItem(
        name: map['name'] as String? ?? '',
        quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {'name': name, 'quantity': quantity};
}

/// What one student still owes from earlier semesters, shown on the circular
/// of [semester] (the next one). The class fees and requirements are the same
/// for the whole class; this is the only part that differs per student. It is
/// shown beside the circular and is never added to the student's tuition.
class CarriedBalance {
  /// The circular it appears on, `YYYY-MM`.
  final String semester;
  final String paymentNumber;

  /// The Bursar ticked "no tuition behind".
  final bool tuitionClear;

  /// Whole UGX still owed; 0 when [tuitionClear].
  final int tuitionBehind;

  /// The Bursar ticked "no requirements behind".
  final bool requirementsClear;
  final List<BalanceItem> requirementsBehind;

  const CarriedBalance({
    required this.semester,
    required this.paymentNumber,
    required this.tuitionClear,
    this.tuitionBehind = 0,
    required this.requirementsClear,
    this.requirementsBehind = const [],
  });

  /// Both boxes ticked: nothing behind.
  const CarriedBalance.clear(this.semester, this.paymentNumber)
      : tuitionClear = true,
        tuitionBehind = 0,
        requirementsClear = true,
        requirementsBehind = const [];

  static String idFor(String semester, String paymentNumber) =>
      '${semester}_$paymentNumber';

  String get id => idFor(semester, paymentNumber);

  bool get isClear => tuitionClear && requirementsClear;

  factory CarriedBalance.fromMap(Map<String, dynamic> map) => CarriedBalance(
        semester: map['semester'] as String,
        paymentNumber: map['paymentNumber'] as String,
        tuitionClear: map['tuitionClear'] as bool? ?? false,
        tuitionBehind: (map['tuitionBehind'] as num?)?.toInt() ?? 0,
        requirementsClear: map['requirementsClear'] as bool? ?? false,
        requirementsBehind: [
          for (final i in map['requirementsBehind'] as List? ?? const [])
            BalanceItem.fromMap(Map<String, dynamic>.from(i as Map)),
        ],
      );

  /// Without the stamp.
  Map<String, dynamic> toMap() => {
        'semester': semester,
        'paymentNumber': paymentNumber,
        'tuitionClear': tuitionClear,
        'tuitionBehind': tuitionBehind,
        'requirementsClear': requirementsClear,
        'requirementsBehind': [for (final i in requirementsBehind) i.toMap()],
      };

  /// What is wrong, in plain words. A ticked box carries nothing; an unticked
  /// box must say what is left.
  List<String> get problems => [
        if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(semester))
          'Use the month the circular is for, like 2027-09.',
        if (!RegExp(r'^[A-Z0-9]{4,10}$').hasMatch(paymentNumber))
          'Enter the payment code (4 to 10 letters or digits).',
        if (tuitionClear && tuitionBehind != 0)
          'Untick "no tuition behind" to give an amount, or clear the amount.',
        if (!tuitionClear && (tuitionBehind <= 0 || tuitionBehind > 100000000))
          'Enter the tuition still owed, or tick "no tuition behind".',
        if (requirementsClear && requirementsBehind.isNotEmpty)
          'Untick "no requirements behind" to list items, or clear the list.',
        if (!requirementsClear &&
            (requirementsBehind.isEmpty || requirementsBehind.length > 40))
          'List the requirements still owed (up to 40), or tick '
              '"no requirements behind".',
        if (requirementsBehind.any(
          (i) => i.name.trim().isEmpty || i.quantity < 1,
        ))
          'Every item owed needs a name and a number of 1 or more.',
      ];
}
