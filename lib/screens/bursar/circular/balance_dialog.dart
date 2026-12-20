import 'package:material_ui/material_ui.dart';

import '../../../core/utils/money.dart';
import '../../../data/models/carried_balance.dart';
import 'balance_rows.dart';
import 'class_draft.dart';
import 'pair_row.dart';

part 'balance_dialog_body.dart';

/// One student's balance from before: two ticks, and when a tick is left
/// off, the tuition owed and a typed list of items. Null if cancelled.
Future<CarriedBalance?> showBalanceDialog(
  BuildContext context,
  String semester,
  BalanceRow row,
) => showDialog<CarriedBalance>(
  context: context,
  builder: (_) => _BalanceDialog(semester: semester, row: row),
);

class _BalanceDialog extends StatefulWidget {
  final String semester;
  final BalanceRow row;

  const _BalanceDialog({required this.semester, required this.row});

  @override
  State<_BalanceDialog> createState() => _BalanceDialogState();
}

class _BalanceDialogState extends State<_BalanceDialog> {
  late final CarriedBalance? _saved = widget.row.saved;
  late bool _tuitionClear = _saved?.tuitionClear ?? false;
  late bool _itemsClear = _saved?.requirementsClear ?? false;
  late final _amount = TextEditingController(text: _startAmount());
  late final List<DraftPair> _items = [
    for (final i in _saved?.requirementsBehind ?? const <BalanceItem>[])
      DraftPair(i.name, i.quantity.toString()),
  ];
  String? _error;

  /// The saved amount, else the balance on the newest record as a hint.
  String _startAmount() {
    final saved = _saved?.tuitionBehind ?? 0;
    final hint = widget.row.latestBalance;
    return saved > 0 ? '$saved' : (hint > 0 ? '$hint' : '');
  }

  @override
  void dispose() {
    _amount.dispose();
    for (final p in _items) {
      p.dispose();
    }
    super.dispose();
  }

  void _save() {
    final balance = CarriedBalance(
      semester: widget.semester,
      paymentNumber: widget.row.paymentNumber,
      tuitionClear: _tuitionClear,
      tuitionBehind: _tuitionClear ? 0 : parseUgx(_amount.text) ?? 0,
      requirementsClear: _itemsClear,
      requirementsBehind: _itemsClear
          ? const []
          : [
              for (final p in _items)
                BalanceItem(
                  name: p.first.text.trim(),
                  quantity: int.tryParse(p.second.text.trim()) ?? 0,
                ),
            ],
    );
    final problems = balance.problems;
    if (problems.isNotEmpty) {
      setState(() => _error = problems.join(' '));
    } else {
      Navigator.pop(context, balance);
    }
  }

  @override
  Widget build(BuildContext context) => _dialog(context);
}
