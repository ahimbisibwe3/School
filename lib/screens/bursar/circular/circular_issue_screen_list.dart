// ignore_for_file: invalid_use_of_protected_member
part of 'circular_issue_screen.dart';

extension _CircularIssueScreenStateList on _CircularIssueScreenState {
  Widget _list(
    List<StudentFee> fees,
    List<CircularClass> classes,
    Map<String, CircularIssue> issued,
  ) {
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final f in fees)
        if (q.isEmpty ||
            f.name.toLowerCase().contains(q) ||
            f.paymentNumber.toLowerCase().contains(q))
          f,
    ];
    final waiting = [
      for (final f in fees)
        if (issued[f.paymentNumber] == null && _blockFor(f, classes) != null) f,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${issued.length} given, ${waiting.length} still to give'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy || waiting.isEmpty
                    ? null
                    : () => _giveAll(waiting, classes, fees),
                icon: const Icon(Icons.send),
                label: const Text('Give all who have not got it'),
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search name or payment code',
                  prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final f in shown)
                CircularIssueRow(
                  fee: f,
                  issue: issued[f.paymentNumber],
                  hasBlock:
                      _blockFor(f, classes, issued[f.paymentNumber]) != null,
                  classLabel: _blockFor(
                    f,
                    classes,
                    issued[f.paymentNumber],
                  )?.label,
                  busy: _busy,
                  onAct: (a) => _act(
                    a,
                    f,
                    _blockFor(f, classes, issued[f.paymentNumber]),
                    issued[f.paymentNumber],
                    classes,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
