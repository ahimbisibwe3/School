import 'circular_payment.dart';

export 'circular_payment.dart';

enum CircularStatus { draft, published }

/// Who a circular is for. A class or a set is the common case; one student is
/// for a special case.
enum CircularScope {
  schoolClass('class', 'Class'),
  classSet('set', 'Set'),
  student('student', 'Student');

  final String key;
  final String label;
  const CircularScope(this.key, this.label);

  static CircularScope fromKey(String? key) => values.firstWhere(
        (s) => s.key == key,
        orElse: () => CircularScope.schoolClass,
      );
}

/// The wording of one semester's circular. Its class blocks and dates are
/// separate documents, so each has its own owner.
class Circular {
  /// The circular's id, also the document id: the date and time it was made,
  /// who it is for, and the target, like `20270105-1432-set-6`. (Still called
  /// `semester` because issued circulars, balances and reminders point to it
  /// by this name.)
  final String semester;

  /// Who it is for, and the class key, set number or payment code.
  final CircularScope scope;
  final String target;

  /// A student's circular: which bio rows it shows (see [bioFields]), and
  /// which sections are left out (see [sections]). Other circulars ignore them.
  final Map<String, bool> bio;
  final List<String> hidden;

  static const bioFields = {
    'name': 'Name',
    'admissionNumber': 'Admission number',
    'paymentCode': 'Payment code',
    'parent': 'Parent or guardian',
    'district': 'District',
    'dateOfBirth': 'Date of birth',
    'phone': 'Student phone',
    'schools': 'Schools attended',
    'setNumber': 'Set',
  };
  static const defaultBio = {
    'name': true,
    'admissionNumber': true,
    'paymentCode': true,
    'parent': true,
    'district': true,
    'dateOfBirth': false,
    'phone': false,
    'schools': false,
    'setNumber': false,
  };
  static const sections = {
    'before': 'From before',
    'requirements': 'Requirements',
    'reporting': 'Reporting',
  };
  final String title;
  final CircularStatus status;
  final String intro;
  final String closing;
  final CircularPayment payment;
  final DateTime? publishedAt;

  const Circular({
    required this.semester,
    required this.title,
    this.scope = CircularScope.schoolClass,
    this.target = '',
    this.bio = defaultBio,
    this.hidden = const [],
    this.status = CircularStatus.draft,
    this.intro = '',
    this.closing = '',
    this.payment = const CircularPayment(),
    this.publishedAt,
  });

  static bool isCircularId(String id) =>
      RegExp(r'^\d{8}-\d{4}-(class|set|student)-[A-Za-z0-9-]{1,48}$')
          .hasMatch(id);

  /// A new id from [now], the scope and the target (letters and digits only;
  /// anything else becomes a dash).
  static String newId(CircularScope scope, String target, DateTime now) {
    String two(int n) => n.toString().padLeft(2, '0');
    final safe = target.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
    return '${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}-${scope.key}-$safe';
  }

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
        scope: CircularScope.fromKey(map['scope'] as String?),
        target: map['target'] as String? ?? '',
        bio: {
          ...defaultBio,
          for (final e in Map<String, dynamic>.from(map['bio'] as Map? ?? const {}).entries)
            if (e.value is bool && bioFields.containsKey(e.key))
              e.key: e.value as bool,
        },
        hidden: [
          for (final h in map['hide'] as List? ?? const [])
            if (sections.containsKey(h)) h as String,
        ],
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
        'scope': scope.key,
        'target': target,
        'bio': bio,
        'hide': hidden,
        'status': 'draft',
        'intro': intro,
        'closing': closing,
        'payment': payment.toMap(),
      };

  List<String> get problems => [
        if (!isCircularId(semester)) 'This circular has no valid id.',
        if (target.isEmpty || target.length > 60)
          'Say who the circular is for.',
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
  Circular copyAsDraft(
    String to, {
    String? title,
    CircularScope? scope,
    String? target,
  }) =>
      Circular(
        semester: to,
        title: title ?? this.title,
        scope: scope ?? this.scope,
        target: target ?? this.target,
        bio: bio,
        hidden: hidden,
        intro: intro,
        closing: closing,
        payment: payment,
      );
}
