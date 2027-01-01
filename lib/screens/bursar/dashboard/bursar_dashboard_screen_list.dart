part of 'bursar_dashboard_screen.dart';

extension _BursarFeeList on _BursarDashboardScreenState {
  Widget _feeList(BuildContext context, List<StudentFee> all) {
    final query = _search.trim().toLowerCase();
    final shown = all
        .where((f) => _filter == null || f.status == _filter)
        .where((f) =>
            f.name.toLowerCase().contains(query) ||
            f.admissionNumber.toLowerCase().contains(query) ||
            f.paymentNumber.toLowerCase().contains(query))
        .toList();
    final collected = shown.fold<int>(0, (sum, f) => sum + f.paid);
    // Overpayments by one student do not reduce what others owe.
    final owed = shown.fold<int>(
        0, (sum, f) => sum + (f.balance > 0 ? f.balance : 0));

    return Column(
      children: [
        _searchField(),
        _statusChips(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '${shown.length} records · Paid ${formatUgx(collected)} · '
            'Owed ${formatUgx(owed)}',
            textAlign: TextAlign.center,
          ),
        ),
        // Exports what the search and filter show.
        _exportButton(context, shown),
        const Divider(),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: shown.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) => _feeTile(context, shown[i]),
          ),
        ),
      ],
    );
  }
}
