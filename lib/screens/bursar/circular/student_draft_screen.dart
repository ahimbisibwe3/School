import 'package:material_ui/material_ui.dart';

import '../../../core/utils/money.dart';
import '../../../data/models/balance_suggestion.dart';
import '../../../data/models/carried_balance.dart';
import '../../../data/models/circular_dates.dart';
import '../../../data/models/circular_payment.dart';
import '../../../data/models/student_draft.dart';
import 'class_draft.dart';
import 'pair_row.dart';

part 'student_draft_screen_bio_box.dart';

part 'student_draft_sections.dart';
part 'student_draft_sections_children.dart';
part 'student_draft_sections_bio_part.dart';
part 'student_draft_sections_before_part.dart';
part 'student_draft_screen_widgets.dart';
part 'student_draft_screen_has.dart';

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
