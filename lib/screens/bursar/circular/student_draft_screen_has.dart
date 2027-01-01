// ignore_for_file: invalid_use_of_protected_member
part of 'student_draft_screen.dart';

extension _StudentDraftScreenStateHas on _StudentDraftScreenState {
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
}
