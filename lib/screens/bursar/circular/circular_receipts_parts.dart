// ignore_for_file: invalid_use_of_protected_member
part of 'circular_receipts_screen.dart';

extension _CircularReceiptsParts on _CircularReceiptsScreenState {
  Widget _content(BuildContext context, List<ReceiptRow> rows, bool draft) {
    if (draft) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Requirements are recorded after the circular is published.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final shown = filterReceiptRows(rows, _query, _filter);
    final done = rows.where((r) => r.complete).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${rows.length} students, $done brought everything'),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search name or payment code',
                  prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in ReceiptFilter.values)
                    ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [for (final r in shown) _tile(context, r)],
          ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, ReceiptRow r) => ListTile(
        title: Text(r.name),
        subtitle: Text(
          '${r.paymentNumber} \u00b7 ${r.classLabel} \u00b7 '
          '${r.received} of ${r.required.length} brought',
        ),
        trailing: Icon(
          r.complete ? Icons.check_circle : Icons.pending_outlined,
        ),
        onTap: () => _edit(r),
      );

  Future<void> _edit(ReceiptRow r) async {
    final next = await showReceiptDialog(context, widget.semester, r);
    if (next == null || !mounted) return;
    await circularAction(context, () => _repository.saveReceipt(next));
  }
}
