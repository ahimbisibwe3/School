// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_dashboard_screen.dart';

extension _BursarFeeParts on _BursarDashboardScreenState {
  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        decoration: const InputDecoration(
          labelText: 'Search name, admission number or payment code',
          prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
        ),
        onChanged: (value) => setState(() => _search = value),
      ),
    );
  }

  Widget _statusChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        children: [
          for (final status in [null, ...FeeStatus.values])
            ChoiceChip(
              label: Text(status?.label ?? 'All'),
              selected: _filter == status,
              onSelected: (_) => setState(() => _filter = status),
            ),
        ],
      ),
    );
  }

  Widget _exportButton(BuildContext context, List<StudentFee> shown) {
    return TextButton.icon(
      onPressed: shown.isEmpty
          ? null
          : () => saveToPhone(
                context,
                'fees-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv',
                feesCsv(shown),
              ),
      icon: const Icon(Icons.download),
      label: const Text('Export CSV'),
    );
  }

  Widget _feeTile(BuildContext context, StudentFee fee) {
    final ids = fee.admissionNumber.isEmpty
        ? fee.paymentNumber
        : '${fee.paymentNumber} · ${fee.admissionNumber}';
    return ListTile(
      title: Text(fee.name),
      subtitle: Text(
        '$ids\nYear ${fee.year}, Sem ${fee.semester} · '
        'Balance ${formatUgx(fee.balance)}',
      ),
      isThreeLine: true,
      trailing: FeeStatusLabel(fee.status),
      onTap: () => context.push(
        widget.readOnly
            ? AppRoutes.principalFeeRecord
            : AppRoutes.bursarRecord,
        extra: fee.id,
      ),
    );
  }
}
