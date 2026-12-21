import 'carried_balance.dart';
import 'circular.dart';
import 'circular_class.dart';
import 'circular_dates.dart';
import 'circular_payment.dart';

/// One detail about the student on his circular, such as `District: Gulu`.
class DraftBioRow {
  final String label;
  final String value;

  /// Shown on the circular. A row with no value is never shown.
  final bool on;

  const DraftBioRow({required this.label, required this.value, this.on = true});

  DraftBioRow copyWith({String? label, String? value, bool? on}) => DraftBioRow(
        label: label ?? this.label,
        value: value ?? this.value,
        on: on ?? this.on,
      );
}

/// One student's circular while the Bursar is still working on it: every
/// part can be edited, and a part can be taken out. [toSnapshot] is what is
/// frozen when it is given to him; a later change is a logged correction.
class StudentDraft {
  /// The parts that can be taken out, by name.
  static const sections = {
    'before': 'From before',
    'fees': 'Fees',
    'plan': 'Payment plan',
    'requirements': 'Requirements',
    'payment': 'How to pay',
    'reporting': 'Reporting',
  };

  final String title;
  final String intro;
  final String closing;
  final CircularPayment payment;

  /// The class heading, fee lines, plan and requirements, as edited.
  final CircularClass block;
  final CircularDates? dates;
  final CarriedBalance? balance;
  final List<DraftBioRow> bio;
  final Set<String> removed;

  const StudentDraft({
    required this.title,
    this.intro = '',
    this.closing = '',
    this.payment = const CircularPayment(),
    required this.block,
    this.dates,
    this.balance,
    this.bio = const [],
    this.removed = const {},
  });

  /// A new draft from the circular's wording and this student's class. The
  /// bio rows start as the circular says (name, number, code, parent and
  /// district on; the rest off), filled from [bioValues] by field name.
  factory StudentDraft.start(
    Circular circular,
    CircularClass block, {
    CircularDates? dates,
    CarriedBalance? balance,
    Map<String, String> bioValues = const {},
  }) =>
      StudentDraft(
        title: circular.title,
        intro: circular.intro,
        closing: circular.closing,
        payment: circular.payment,
        block: block,
        dates: dates,
        balance: balance,
        bio: [
          for (final e in Circular.bioFields.entries)
            DraftBioRow(
              label: e.value,
              value: bioValues[e.key] ?? '',
              on: circular.bio[e.key] ?? false,
            ),
        ],
        removed: {...circular.hidden.where(sections.containsKey)},
      );

  /// The draft of a circular already given, to correct it. Every row it
  /// showed is on; rows that were off are not kept in a frozen copy.
  factory StudentDraft.fromSnapshot(Map<String, dynamic> s) {
    Map<String, dynamic> map(Object? v) =>
        Map<String, dynamic>.from(v as Map? ?? const {});
    return StudentDraft(
      title: s['title'] as String? ?? '',
      intro: s['intro'] as String? ?? '',
      closing: s['closing'] as String? ?? '',
      payment: CircularPayment.fromMap(map(s['payment'])),
      block: CircularClass.fromMap(map(s['class'])),
      dates: s['dates'] == null ? null : CircularDates.fromMap(map(s['dates'])),
      balance:
          s['balance'] == null ? null : CarriedBalance.fromMap(map(s['balance'])),
      bio: [
        for (final r in s['bio'] as List? ?? const [])
          if (r is Map && r['label'] is String && r['value'] is String)
            DraftBioRow(label: r['label'] as String, value: r['value'] as String),
      ],
      removed: {
        for (final h in s['hidden'] as List? ?? const [])
          if (h is String && sections.containsKey(h)) h,
      },
    );
  }

  StudentDraft copyWith({
    String? title,
    String? intro,
    String? closing,
    CircularPayment? payment,
    CircularClass? block,
    CircularDates? dates,
    bool clearDates = false,
    CarriedBalance? balance,
    bool clearBalance = false,
    List<DraftBioRow>? bio,
    Set<String>? removed,
  }) =>
      StudentDraft(
        title: title ?? this.title,
        intro: intro ?? this.intro,
        closing: closing ?? this.closing,
        payment: payment ?? this.payment,
        block: block ?? this.block,
        dates: clearDates ? null : dates ?? this.dates,
        balance: clearBalance ? null : balance ?? this.balance,
        bio: bio ?? this.bio,
        removed: removed ?? this.removed,
      );

  bool has(String section) => !removed.contains(section);

  /// The same draft with a part taken out, or put back.
  StudentDraft withSection(String section, {required bool on}) => copyWith(
        removed: on
            ? ({...removed}..remove(section))
            : ({...removed, if (sections.containsKey(section)) section}),
      );

  /// The rows that will be shown: on, and with something to say.
  List<DraftBioRow> get shownBio => [
        for (final r in bio)
          if (r.on && r.value.trim().isNotEmpty && r.label.trim().isNotEmpty) r,
      ];

  /// What is wrong, in plain words. Parts taken out are not checked.
  List<String> get problems => [
        if (title.trim().isEmpty) 'Give the circular a title.',
        if (block.label.trim().isEmpty) 'Give the class a heading.',
        if (has('fees') && block.lines.isEmpty) 'Add the fee lines, or take out Fees.',
        if (has('fees') && block.lines.any((l) => l.name.trim().isEmpty || l.amount < 0))
          'Every fee line needs a name and an amount.',
        if (has('requirements') && block.requirements.any((r) => r.name.trim().isEmpty))
          'Every requirement needs a name.',
        if (has('reporting') && dates != null) ...dates!.problems,
        if (has('before') && balance != null) ...balance!.problems,
        if (shownBio.length > 12) 'Show at most 12 details about the student.',
      ];

  /// What is frozen onto the student's circular. The same shape the Worker
  /// already reads, with the removed parts named in `hidden`.
  Map<String, dynamic> toSnapshot() => {
        'title': title,
        'intro': intro,
        'closing': closing,
        'payment': payment.toMap(),
        'class': block.toMap(),
        'dates': dates?.toMap(),
        'balance': balance?.toMap(),
        'bio': [
          for (final r in shownBio)
            {'label': r.label.trim(), 'value': r.value.trim()},
        ],
        'hidden': [
          for (final s in sections.keys)
            if (removed.contains(s)) s,
        ],
      };
}
