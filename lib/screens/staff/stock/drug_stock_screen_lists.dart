part of 'drug_stock_screen.dart';

String _day(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

extension _DrugStockLists on _DrugStockScreenState {
  Widget _stockTab(bool canChange) {
    return StreamBuilder<List<DrugStockItem>>(
      stream: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AppEmptyState(
            icon: Icons.error_outline,
            title: 'The stock could not be loaded',
            message: 'Check your connection and try again.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!;
        if (items.isEmpty) {
          return AppEmptyState(
            icon: Icons.medication_outlined,
            title: 'No drugs yet',
            message: canChange
                ? 'Add the first drug with its quantity and re-order level.'
                : 'The Nurse has not added any drugs.',
          );
        }
        final now = DateTime.now();
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          itemCount: items.length,
          itemBuilder: (context, i) => _itemCard(items[i], now, canChange),
        );
      },
    );
  }

  Widget _itemCard(DrugStockItem item, DateTime now, bool canChange) {
    final scheme = Theme.of(context).colorScheme;
    final flags = <(String, Color)>[
      if (item.isOut) ('Out of stock', scheme.error),
      if (item.isLow) ('Running low', Colors.orange.shade800),
      if (item.isExpired(now)) ('Expired', scheme.error),
      if (item.expiresSoon(now)) ('Expires soon', Colors.orange.shade800),
    ];
    return Card(
      child: ListTile(
        title: Text(item.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${item.quantity} ${item.unit}'
                '${item.reorderLevel > 0 ? ' · re-order at ${item.reorderLevel}' : ''}'
                '${item.expiryDate != null ? ' · expires ${item.expiryDate}' : ''}'),
            if (flags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final (label, color) in flags)
                      Text(label,
                          style: TextStyle(
                              color: color, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        ),
        trailing: canChange ? const Icon(Icons.more_vert) : null,
        onTap: canChange ? () => _itemActions(item) : null,
      ),
    );
  }

  Widget _historyTab() {
    return StreamBuilder<List<DrugStockLogEntry>>(
      stream: _log,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AppEmptyState(
            icon: Icons.error_outline,
            title: 'The history could not be loaded',
            message: 'Check your connection and try again.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final lines = snapshot.data!;
        if (lines.isEmpty) {
          return const AppEmptyState(
            icon: Icons.history,
            title: 'Nothing yet',
            message: 'Every change to the stock is listed here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: lines.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final l = lines[i];
            final change = l.change == 0
                ? 'Details changed'
                : l.change > 0
                    ? '+${l.change}'
                    : '${l.change}';
            return ListTile(
              title: Text('${l.itemName}: $change'),
              subtitle: Text(
                '${l.reason} · ${l.byName}'
                '${l.at == null ? '' : ' · ${_day(l.at!)}'}'
                ' · now ${l.quantityAfter}',
              ),
            );
          },
        );
      },
    );
  }
}
