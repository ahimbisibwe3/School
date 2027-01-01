import 'carried_balance.dart';
import 'circular.dart';
import 'circular_class.dart';
import 'circular_dates.dart';

part 'student_draft_bio_row.dart';
part 'student_draft_out.dart';
part 'student_draft_parts.dart';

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
      _draftStart(circular, block, dates, balance, bioValues);

  /// The draft of a circular already given, to correct it. Every row it
  /// showed is on; rows that were off are not kept in a frozen copy.
  factory StudentDraft.fromSnapshot(Map<String, dynamic> s) {
    return _draftFromSnapshot(s);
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
      _draftCopy(this, title, intro, closing, payment, block, dates,
          clearDates, balance, clearBalance, bio, removed);

  bool has(String section) => !removed.contains(section);

  /// The same draft with a part taken out, or put back.
  StudentDraft withSection(String section, {required bool on}) => copyWith(
        removed: on
            ? ({...removed}..remove(section))
            : ({...removed, if (sections.containsKey(section)) section}),
      );

  /// The rows that will be shown: on, and with something to say.
  List<DraftBioRow> get shownBio => _draftShownBio(this);

  /// What is wrong, in plain words. Parts taken out are not checked.
  List<String> get problems => _draftProblems(this);

  /// What is frozen onto the student's circular. The same shape the Worker
  /// already reads, with the removed parts named in `hidden`.
  Map<String, dynamic> toSnapshot() => _draftToSnapshot(this);
}
