import 'circular_payment.dart';

export 'circular_payment.dart';
part 'circular_to_map.dart';
part 'circular_enums.dart';
part 'circular_parts.dart';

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
  /// The opening wording a new circular starts with; the Bursar edits it.
  static const defaultIntro =
      'Dear Parent / Guardian,\n'
      'We are pleased to share the fees and requirements for the coming '
      'semester. Please read this circular carefully, make your payments as '
      'described below, and bring the requirements listed for your class.';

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

  static bool isCircularId(String id) => _circularIsId(id);

  /// A new id from [now], the scope and the target (letters and digits only;
  /// anything else becomes a dash).
  static String newId(CircularScope scope, String target, DateTime now) =>
      _circularNewId(scope, target, now);

  bool get isDraft => status == CircularStatus.draft;

  /// [publishedAt] arrives separately because the database hands over a
  /// timestamp type that plain models do not know.
  factory Circular.fromMap(
    String semester,
    Map<String, dynamic> map, {
    DateTime? publishedAt,
  }) =>
      _circularFromMap(semester, map, publishedAt);

  List<String> get problems => _circularProblems(this);
}
