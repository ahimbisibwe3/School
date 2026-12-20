/// True for a real calendar day written `YYYY-MM-DD`.
bool isRealDay(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
  final parsed = DateTime.tryParse(value);
  // DateTime rolls 2027-02-30 over to March; a real day reads back the same.
  return parsed != null &&
      parsed.toIso8601String().substring(0, 10) == value;
}

/// One dated part-payment.
class Instalment {
  final int amount;
  final String due;

  const Instalment({required this.amount, required this.due});

  factory Instalment.fromMap(Map<String, dynamic> map) => Instalment(
        amount: (map['amount'] as num?)?.toInt() ?? 0,
        due: map['due'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {'amount': amount, 'due': due};
}

/// How a class pays: a minimum at the start, dated instalments, and when the
/// rest must be cleared.
class CircularPlan {
  final int startMinimum;
  final List<Instalment> instalments;
  final String clearBy;

  const CircularPlan({
    required this.startMinimum,
    this.instalments = const [],
    this.clearBy = '',
  });

  factory CircularPlan.fromMap(Map<String, dynamic> map) => CircularPlan(
        startMinimum: (map['startMinimum'] as num?)?.toInt() ?? 0,
        instalments: [
          for (final i in map['instalments'] as List? ?? const [])
            Instalment.fromMap(Map<String, dynamic>.from(i as Map)),
        ],
        clearBy: map['clearBy'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'startMinimum': startMinimum,
        'instalments': [for (final i in instalments) i.toMap()],
        'clearBy': clearBy,
      };

  /// The minimum plus every instalment.
  int get scheduled =>
      instalments.fold(startMinimum, (sum, i) => sum + i.amount);
}
