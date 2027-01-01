part of 'result_pdf.dart';

/// The semester circular as an A4 letter laid out like the school's printed
/// one: letterhead, date, "RE:" line, six numbered sections and the
/// Registrar's signature. All [blocks] share one fee table with a column for
/// each class. [dates] are the Registrar's reporting dates by class key.
/// With [studentName] and [balance] section 1 holds that student's own details
/// and balance from before; without them its lines are left to fill in by
/// hand.
Uint8List circularPdf(
  Circular circular,
  List<CircularClass> blocks, {
  Map<String, CircularDates> dates = const {},
  Uint8List? logo,
  String? studentName,
  String? paymentNumber,
  CarriedBalance? balance,
  List<(String, String)> bio = const [],

  /// Parts taken out of this student's circular (see `StudentDraft.sections`).
  Set<String> removed = const {},
  String schoolName = 'configsch',

  /// The school's name, address, contacts, motto; they take the place of
  /// [schoolName] when set.
  SchoolBio? school,

  /// Who signs the foot of the letter; "Registrar" alone when null.
  PrintedSignature? registrar,
}) {
  final size = logo == null ? null : jpegSize(logo);
  final page = _ResultLayout(545);
  final name = school != null && school.name.trim().isNotEmpty
      ? school.name.trim()
      : schoolName;
  final phone = school?.phone.trim() ?? '';
  _circularHeading(
    page,
    circular,
    name,
    size,
    address: school?.address ?? '',
    phone: phone.isEmpty || phone.toLowerCase().startsWith('tel')
        ? phone
        : 'Tel: $phone',
    email: school?.email ?? '',
  );
  _circularDate(page, circular);
  _para(
    page,
    [('RE: COMMUNICATION FROM THE ACCOUNTS OFFICE.', true)],
    after: 8,
  );
  _para(page, [('Dear Parents, Guardians and Students,', false)]);
  for (final paragraph in circular.intro.split(RegExp(r'\n\s*\n|\n'))) {
    if (paragraph.trim().isNotEmpty) _para(page, [(paragraph.trim(), false)]);
  }

  var n = 1;
  _circularStudent(
    page,
    n++,
    studentName,
    paymentNumber,
    removed.contains('before') ? null : balance,
    bio: bio,
  );
  if (blocks.isNotEmpty) {
    if (!removed.contains('fees')) _circularFees(page, n++, blocks);
    if (!removed.contains('plan')) _circularPlan(page, n++, blocks);
    if (!removed.contains('requirements')) {
      _circularRequirements(page, n++, blocks);
    }
  }
  if (!removed.contains('payment')) {
    _circularPayment(page, n++, circular.payment);
  }
  if (blocks.isNotEmpty && !removed.contains('reporting')) {
    _circularReporting(page, n++, blocks, dates);
  }
  if (circular.closing.trim().isNotEmpty) {
    for (final paragraph in circular.closing.split(RegExp(r'\n\s*\n|\n'))) {
      if (paragraph.trim().isNotEmpty) {
        _para(page, [(paragraph.trim(), false)]);
      }
    }
  }
  _para(page, [('Thank you.', false)], after: 0);
  _circularSignature(page, registrar ?? _signedInDates(dates));
  _circularFooters(page, school?.motto ?? '');
  return _assemble(
    [for (final p in page.pages) p.toString()],
    {if (size != null) 'Logo': (logo!, size)},
    serif: true,
  );
}
