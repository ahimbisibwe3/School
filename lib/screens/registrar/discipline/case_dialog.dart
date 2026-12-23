import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/discipline_case.dart';
import '../../../data/repositories/discipline_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/date_field.dart';

part 'case_dialog_save.dart';

class CaseDialog extends StatefulWidget {
  final DisciplineRepository repository;
  final String admissionNumber;

  /// The case being changed, or null for a new one.
  final DisciplineCase? item;

  const CaseDialog({super.key, 
    required this.repository,
    required this.admissionNumber,
    required this.item,
  });

  @override
  State<CaseDialog> createState() => _CaseDialogState();
}

class _CaseDialogState extends State<CaseDialog> {
  final _form = GlobalKey<FormState>();
  late final _id = widget.item?.id ?? widget.repository.newId();
  late final _date = TextEditingController(
    text: widget.item?.date ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
  );
  late final _offence = TextEditingController(text: widget.item?.offence);
  late final _action = TextEditingController(text: widget.item?.action);
  late CaseStatus _status = widget.item?.status ?? CaseStatus.open;
  late bool _visible = widget.item?.visible ?? false;
  bool _busy = false;
  AppFailure? _error;

  @override
  void dispose() {
    _date.dispose();
    _offence.dispose();
    _action.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Record a case' : 'Change case'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DateField(controller: _date, label: 'Date'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _offence,
              decoration: const InputDecoration(labelText: 'Offence'),
              maxLength: DisciplineCase.maxText,
              minLines: 1,
              maxLines: 4,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Describe the offence' : null,
            ),
            TextFormField(
              controller: _action,
              decoration: const InputDecoration(labelText: 'Action taken'),
              maxLength: DisciplineCase.maxText,
              minLines: 1,
              maxLines: 4,
            ),
            DropdownButtonFormField<CaseStatus>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: [
                for (final status in CaseStatus.values)
                  DropdownMenuItem(value: status, child: Text(status.label)),
              ],
              onChanged: (status) => _status = status ?? _status,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Student can see this'),
              value: _visible,
              onChanged:
                  _busy ? null : (value) => setState(() => _visible = value),
            ),
            if (_error != null) AppInlineError(failure: _error!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
