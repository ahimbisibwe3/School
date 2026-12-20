import 'circular_payment.dart';

export 'circular_payment.dart';

enum CircularStatus { draft, published }

/// The wording of one semester's circular. Its class blocks and dates are
/// separate documents, so each has its own owner.
class Circular {
  /// `YYYY-MM`, the month the semester starts. Also the document id.
  final String semester;
  final String title;
  final CircularStatus status;
  final String intro;
  final String closing;
  final CircularPayment payment;
  final DateTime? publishedAt;

  const Circular({
    required this.semester,
    required this.title,
    this.status = CircularStatus.draft,
    this.intro = '',
    this.closing = '',
    this.payment = const CircularPayment(),
    this.publishedAt,
  });

  static bool isSemesterId(String id) =>
      RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(id);

  bool get isDraft => status == CircularStatus.draft;

  /// [publishedAt] arrives separately because the database hands over a
  /// timestamp type that plain models do not know.
  factory Circular.fromMap(
    String semester,
    Map<String, dynamic> map, {
    DateTime? publishedAt,
  }) =>
      Circular(
        semester: semester,
        title: map['title'] as String? ?? '',
        status: map['status'] == 'published'
            ? CircularStatus.published
            : CircularStatus.draft,
        intro: map['intro'] as String? ?? '',
        closing: map['closing'] as String? ?? '',
        payment: CircularPayment.fromMap(
          Map<String, dynamic>.from(map['payment'] as Map? ?? const {}),
        ),
        publishedAt: publishedAt,
      );

  /// What a draft writes, without the stamp. Publishing sets the status and
  /// `publishedAt` itself.
  Map<String, dynamic> toMap() => {
        'semester': semester,
        'title': title.trim(),
        'status': 'draft',
        'intro': intro,
        'closing': closing,
        'payment': payment.toMap(),
      };

  List<String> get problems => [
        if (!isSemesterId(semester))
          'Use the month the semester starts, like 2027-09.',
        if (title.trim().isEmpty || title.trim().length > 120)
          'Give the circular a title of up to 120 letters.',
        if (intro.length > 2000 || closing.length > 2000)
          'The opening and closing wording are limited to 2000 letters each.',
        if (payment.bankName.length > 60 ||
            payment.accountName.length > 80 ||
            payment.accountNumber.length > 30)
          'A bank detail is too long.',
      ];

  /// A new draft for [to] with the same wording and payment details.
  Circular copyAsDraft(String to, {String? title}) => Circular(
        semester: to,
        title: title ?? this.title,
        intro: intro,
        closing: closing,
        payment: payment,
      );
}
