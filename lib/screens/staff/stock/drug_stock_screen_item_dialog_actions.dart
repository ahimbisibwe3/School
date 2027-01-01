// ignore_for_file: invalid_use_of_protected_member
part of 'drug_stock_screen.dart';

extension _ItemDialogStatePickDate on _ItemDialogState {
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
}
