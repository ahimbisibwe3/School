part of 'drug_stock_screen.dart';

extension _DrugStockListsMore on _DrugStockScreenState {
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
