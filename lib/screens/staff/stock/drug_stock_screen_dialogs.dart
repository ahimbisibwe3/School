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
              leading: const Icon(Icons.edit_outlined),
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

class _ItemForm {
  final String name;
  final String unit;
  final int reorderLevel;
  final String? expiryDate;
  final int? quantity;
  const _ItemForm(this.name, this.unit, this.reorderLevel, this.expiryDate,
      this.quantity);
}

/// Adding a drug (no [item]: with its opening quantity) or changing one.
class _ItemDialog extends StatefulWidget {
  final DrugStockItem? item;
  const _ItemDialog({this.item});

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _unit = TextEditingController(text: widget.item?.unit);
  late final _reorder =
      TextEditingController(text: '${widget.item?.reorderLevel ?? 0}');
  final _quantity = TextEditingController();
  late DateTime? _expiry = widget.item?.expiry;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _reorder.dispose();
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 15),
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  void _save() {
    final name = _name.text.trim();
    final unit = _unit.text.trim();
    final reorder = int.tryParse(_reorder.text.trim());
    final quantity = int.tryParse(_quantity.text.trim());
    if (name.length < 2 || unit.isEmpty) {
      setState(() => _error = 'Enter the drug name and its unit.');
      return;
    }
    if (reorder == null || reorder < 0) {
      setState(() => _error = 'Enter the re-order level (0 for none).');
      return;
    }
    if (widget.item == null && (quantity == null || quantity < 0)) {
      setState(() => _error = 'Enter the quantity you have now.');
      return;
    }
    Navigator.pop(
      context,
      _ItemForm(name, unit, reorder, _expiry == null ? null : _day(_expiry!),
          widget.item == null ? quantity : null),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Add a drug' : 'Change details'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Drug name', hintText: 'Paracetamol 500 mg'),
            ),
            TextField(
              controller: _unit,
              decoration: const InputDecoration(
                  labelText: 'Unit', hintText: 'tablets, bottles, vials'),
            ),
            if (widget.item == null)
              TextField(
                controller: _quantity,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Quantity now'),
              ),
            TextField(
              controller: _reorder,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Re-order level',
                helperText: 'The office is warned when stock falls to this.',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(_expiry == null
                      ? 'No expiry date'
                      : 'Expires ${_day(_expiry!)}'),
                ),
                TextButton(
                    onPressed: _pickDate, child: const Text('Expiry date')),
                if (_expiry != null)
                  IconButton(
                    tooltip: 'Clear the date',
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() => _expiry = null),
                  ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _AdjustForm {
  final int amount;
  final String reason;
  const _AdjustForm(this.amount, this.reason);
}

/// Taking stock out or adding it: how many, and why.
class _AdjustDialog extends StatefulWidget {
  final DrugStockItem item;
  final bool taking;
  const _AdjustDialog({required this.item, required this.taking});

  @override
  State<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends State<_AdjustDialog> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _save() {
    final amount = int.tryParse(_amount.text.trim());
    final reason = _reason.text.trim();
    if (amount == null || amount < 1) {
      setState(() => _error = 'Enter how many (1 or more).');
      return;
    }
    if (widget.taking && amount > widget.item.quantity) {
      setState(() => _error =
          'Only ${widget.item.quantity} ${widget.item.unit} in stock.');
      return;
    }
    if (reason.isEmpty) {
      setState(() => _error = 'Say why: dispensed, expired, delivery...');
      return;
    }
    Navigator.pop(context, _AdjustForm(amount, reason));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.taking ? 'Take out' : 'Add'} ${widget.item.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'How many ${widget.item.unit}',
              helperText: '${widget.item.quantity} in stock now',
            ),
          ),
          TextField(
            controller: _reason,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Reason'),
          ),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
