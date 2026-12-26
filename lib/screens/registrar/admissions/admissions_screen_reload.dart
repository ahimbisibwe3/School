// ignore_for_file: invalid_use_of_protected_member
part of 'admissions_screen.dart';

extension _AdmissionsScreenStateReload on _AdmissionsScreenState {
  Future<void> _reload() async {
    final next = _api.applications();
    setState(() => _records = next);
    // The builder shows any error.
    await next.then((_) {}, onError: (_) {});
  }

  Widget _list(List<AdmissionRecord> all) {
    final intakes = {for (final r in all) r.intake}.toList()..sort();
    final shown = [
      for (final r in all)
        if ((_intake == null || r.intake == _intake) &&
            (_stage == null || r.stage == _stage) &&
            r.matches(_query))
          r,
    ];
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
              labelText: 'Name or reference',
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final intake in <String?>[null, ...intakes])
                ChoiceChip(
                  label: Text(intake == null ? 'All' : intakeTitle(intake)),
                  selected: _intake == intake,
                  onSelected: (_) => setState(() => _intake = intake),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final stage in <String?>[
                null,
                'new',
                'contacted',
                'admitted',
                'rejected',
              ])
                ChoiceChip(
                  label: Text(stage == null ? 'Any stage' : stageLabel(stage)),
                  selected: _stage == stage,
                  onSelected: (_) => setState(() => _stage = stage),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('${shown.length} of ${all.length}'),
          ),
          for (final record in shown)
            Card(
              child: ListTile(
                title: Text(record.fullName),
                subtitle: Text(
                  '${record.reference}\n'
                  '${record.admittedNumber.isNotEmpty ? 'Admitted: ${record.admittedNumber}' : record.stage == 'new' ? (record.programmes.isEmpty ? '' : programmeLabel(record.programmes.first)) : stageLabel(record.stage)}',
                ),
                isThreeLine: true,
                trailing: record.paymentStatus == 'confirmed'
                    ? const Icon(Icons.verified, semanticLabel: 'Fee paid')
                    : const Icon(Icons.hourglass_empty,
                        semanticLabel: 'Fee not confirmed'),
                onTap: () async {
                  // Admitted: go straight to the student. The application is
                  // one tap away from there (View application).
                  if (record.admittedNumber.isNotEmpty &&
                      await openStudentOf(context, record.admittedNumber)) {
                    return;
                  }
                  if (!mounted) return;
                  final admitted = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => AdmissionDetailScreen(record: record),
                    ),
                  );
                  if (admitted == true && mounted) await _reload();
                },
              ),
            ),
        ],
      ),
    );
  }
}
