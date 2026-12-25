import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:intl/intl.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'payment_dialog_is_correction.dart';
part 'payment_dialog_date.dart';

class PaymentDialog extends StatefulWidget {
  final FeeRepository repository;
  final String feeId;
  const PaymentDialog({super.key, required this.repository, required this.feeId});

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  PaymentMethod _method = PaymentMethod.bank;
  DateTime _paidAt = DateTime.now();
  AppFailure? _error;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record payment'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _method,
                decoration: const InputDecoration(labelText: 'Method'),
                items: [
                  for (final m in PaymentMethod.selectable)
                    DropdownMenuItem(value: m, child: Text(m.label)),
                ],
                onChanged: (m) => setState(() => _method = m!),
              ),
              _paidAtTile(),
              AppTextField(
                controller: _amount,
                label: _isCorrection
                    ? 'Amount (use - to subtract)'
                    : 'Amount (UGX)',
                keyboardType: _isCorrection
                    ? const TextInputType.numberWithOptions(signed: true)
                    : TextInputType.number,
                validator: (v) {
                  final value =
                      parseUgx(v ?? '', allowNegative: _isCorrection);
                  return value == null || value == 0 ? 'Enter an amount' : null;
                },
              ),
              AppTextField(
                controller: _reference,
                label: _isCorrection ? 'Reason' : 'Receipt or slip number',
                validator: (v) {
                  final length = (v ?? '').trim().length;
                  return length < 1 || length > 100 ? 'Required' : null;
                },
              ),
              if (_error != null) AppInlineError(failure: _error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
