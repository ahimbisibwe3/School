part of 'drug_stock_screen.dart';

extension _DrugStockDialogs on _DrugStockScreenState {
  Future<void> _addItem() async {
    final form = await showDialog<_ItemForm>(
      context: context,
      builder: (_) => const _ItemDialog(),
    );
    if (form == null) return;
    await _run(() async {
      await _api.saveStockItem(
        name: form.name,
        unit: form.unit,
        reorderLevel: form.reorderLevel,
        expiryDate: form.expiryDate,
        quantity: form.quantity,
      );
      return null;
    }, '${form.name} added.');
  }

  Future<void> _itemActions(DrugStockItem item) async {
    final pick = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(item.name,
                  style: Theme.of(sheet).textTheme.titleMedium),
              subtitle: Text('${item.quantity} ${item.unit} in stock'),
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('Take out stock'),
              onTap: () => Navigator.pop(sheet, 'out'),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('Add stock'),
              onTap: () => Navigator.pop(sheet, 'in'),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.pencil),
              title: const Text('Change name, re-order level or expiry'),
              onTap: () => Navigator.pop(sheet, 'edit'),
            ),
          ],
        ),
      ),
    );
    if (pick == null || !mounted) return;
    if (pick == 'edit') return _editItem(item);
    final adjust = await showDialog<_AdjustForm>(
      context: context,
      builder: (_) => _AdjustDialog(item: item, taking: pick == 'out'),
    );
    if (adjust == null) return;
    await _run(
      () => _api.adjustStock(
        itemId: item.id,
        change: pick == 'out' ? -adjust.amount : adjust.amount,
        reason: adjust.reason,
      ),
      pick == 'out' ? 'Stock taken out.' : 'Stock added.',
    );
  }

  Future<void> _editItem(DrugStockItem item) async {
    final form = await showDialog<_ItemForm>(
      context: context,
      builder: (_) => _ItemDialog(item: item),
    );
    if (form == null) return;
    await _run(() async {
      await _api.saveStockItem(
        id: item.id,
        name: form.name,
        unit: form.unit,
        reorderLevel: form.reorderLevel,
        expiryDate: form.expiryDate,
      );
      return null;
    }, 'Saved.');
  }
}
