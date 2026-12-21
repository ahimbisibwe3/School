import 'package:material_ui/material_ui.dart';

import '../../../core/utils/money.dart';
import '../../../data/models/balance_suggestion.dart';
import '../../../data/models/carried_balance.dart';
import '../../../data/models/circular_dates.dart';
import '../../../data/models/circular_payment.dart';
import '../../../data/models/student_draft.dart';
import 'class_draft.dart';
import 'pair_row.dart';

part 'student_draft_sections.dart';

/// Opens one student's circular as an editable draft. Returns the edited
/// draft, or null if the Bursar goes back without saving.
Future<StudentDraft?> editStudentDraft(
  BuildContext context, {
  required String studentName,
  required String semester,
  required String paymentNumber,
  required StudentDraft draft,
  BalanceSuggestion? suggestion,
  bool correcting = false,
}) => Navigator.of(context).push<StudentDraft>(
  MaterialPageRoute(
    builder: (_) => StudentDraftScreen(
      studentName: studentName,
      semester: semester,
      paymentNumber: paymentNumber,
      draft: draft,
      suggestion: suggestion,
      correcting: correcting,
    ),
  ),
);

/// The boxes of one detail row about the student.
class _BioBox {
  final label = TextEditingController();
  final value = TextEditingController();
  bool on;

  _BioBox(DraftBioRow row) : on = row.on {
    label.text = row.label;
    value.text = row.value;
  }

  void dispose() {
    label.dispose();
    value.dispose();
  }
}

class StudentDraftScreen extends StatefulWidget {
  final String studentName;
  final String semester;
  final String paymentNumber;
  final StudentDraft draft;

  /// Offered tuition and requirements behind, shown as a suggestion.
  final BalanceSuggestion? suggestion;
  final bool correcting;

  const StudentDraftScreen({
    super.key,
    required this.studentName,
    required this.semester,
    required this.paymentNumber,
    required this.draft,
    this.suggestion,
    this.correcting = false,
  });

  @override
  State<StudentDraftScreen> createState() => _StudentDraftScreenState();
}

class _StudentDraftScreenState extends State<StudentDraftScreen> {
  late final _title = TextEditingController(text: widget.draft.title);
  late final _intro = TextEditingController(text: widget.draft.intro);
  late final _closing = TextEditingController(text: widget.draft.closing);
  late final ClassDraft _block = ClassDraft(widget.draft.block);
  late final List<_BioBox> _bio = [
    for (final r in widget.draft.bio) _BioBox(r),
  ];
  late final Set<String> _removed = {...widget.draft.removed};

  late final _bank = TextEditingController(text: widget.draft.payment.bankName);
  late final _accountName = TextEditingController(
    text: widget.draft.payment.accountName,
  );
  late final _accountNumber = TextEditingController(
    text: widget.draft.payment.accountNumber,
  );
  late bool _schoolPay = widget.draft.payment.schoolPay;
  late bool _noCash = widget.draft.payment.noCash;

  late final _date = TextEditingController(
    text: widget.draft.dates?.reportingDate ?? '',
  );
  late final _time = TextEditingController(
    text: widget.draft.dates?.reportingTime ?? '',
  );
  late final _note = TextEditingController(text: widget.draft.dates?.note ?? '');

  /// The "from before" part: filled in, or not yet.
  late bool _balanceOn = widget.draft.balance != null;
  late bool _tuitionClear = widget.draft.balance?.tuitionClear ?? false;
  late bool _itemsClear = widget.draft.balance?.requirementsClear ?? false;
  late final _owed = TextEditingController(
    text: (widget.draft.balance?.tuitionBehind ?? 0) > 0
        ? '${widget.draft.balance!.tuitionBehind}'
        : '',
  );
  late final List<DraftPair> _owedItems = [
    for (final i in widget.draft.balance?.requirementsBehind ?? const [])
      DraftPair(i.name, '${i.quantity}'),
  ];

  List<String> _problems = const [];

  @override
  void dispose() {
    for (final c in [
      _title,
      _intro,
      _closing,
      _bank,
      _accountName,
      _accountNumber,
      _date,
      _time,
      _note,
      _owed,
    ]) {
      c.dispose();
    }
    _block.dispose();
    for (final b in _bio) {
      b.dispose();
    }
    for (final p in _owedItems) {
      p.dispose();
    }
    super.dispose();
  }

  bool _has(String section) => !_removed.contains(section);

  /// The draft as the boxes now stand.
  StudentDraft _collect() {
    final old = widget.draft;
    final dates = _date.text.trim().isEmpty && _time.text.trim().isEmpty
        ? null
        : CircularDates(
            reportingDate: _date.text.trim(),
            reportingTime: _time.text.trim(),
            note: _note.text,
          );
    return StudentDraft(
      title: _title.text.trim(),
      intro: _intro.text.trim(),
      closing: _closing.text.trim(),
      payment: CircularPayment(
        schoolPay: _schoolPay,
        noCash: _noCash,
        bankName: _bank.text.trim(),
        accountName: _accountName.text.trim(),
        accountNumber: _accountNumber.text.trim(),
      ),
      block: _block.build(
        old.block.programType,
        old.block.year,
        old.block.semester,
      ),
      dates: dates,
      balance: _balanceOn
          ? CarriedBalance(
              semester: widget.semester,
              paymentNumber: widget.paymentNumber,
              tuitionClear: _tuitionClear,
              tuitionBehind: _tuitionClear ? 0 : parseUgx(_owed.text) ?? 0,
              requirementsClear: _itemsClear,
              requirementsBehind: _itemsClear
                  ? const []
                  : [
                      for (final p in _owedItems)
                        BalanceItem(
                          name: p.first.text.trim(),
                          quantity: int.tryParse(p.second.text.trim()) ?? 0,
                        ),
                    ],
            )
          : null,
      bio: [
        for (final b in _bio)
          DraftBioRow(label: b.label.text, value: b.value.text, on: b.on),
      ],
      removed: {..._removed},
    );
  }

  void _save() {
    final draft = _collect();
    final problems = [
      if (draft.has('fees') || draft.has('plan'))
        ..._block.textProblems,
      if (_balanceOn && _has('before') && !_tuitionClear &&
          _owed.text.trim().isNotEmpty && parseUgx(_owed.text) == null)
        'The tuition owed is whole shillings, like 250000.',
      ...draft.problems,
    ];
    if (problems.isNotEmpty) {
      setState(() => _problems = problems);
      return;
    }
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.studentName),
      actions: [
        TextButton(
          onPressed: _save,
          child: Text(widget.correcting ? 'Done' : 'Use this'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: _children(context),
    ),
  );
}
