part of 'drug_stock_screen.dart';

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

