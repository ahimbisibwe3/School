import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/placement.dart';
import '../../../data/repositories/placement_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/date_field.dart';

part 'placement_dialog_save.dart';

class PlacementDialog extends StatefulWidget {
  final PlacementRepository repository;
  final String admissionNumber;

  /// The placement being changed, or null for a new one.
  final Placement? placement;

  const PlacementDialog({super.key, 
    required this.repository,
    required this.admissionNumber,
    required this.placement,
  });

  @override
  State<PlacementDialog> createState() => _PlacementDialogState();
}

class _PlacementDialogState extends State<PlacementDialog> {
  final _form = GlobalKey<FormState>();
  late final _id = widget.placement?.id ?? widget.repository.newId();
  late final _hospital =
      TextEditingController(text: widget.placement?.hospital);
  late final _activities =
      TextEditingController(text: widget.placement?.activities);
  late final _experience =
      TextEditingController(text: widget.placement?.experience);
  late final _start = TextEditingController(text: widget.placement?.startDate);
  late final _end = TextEditingController(text: widget.placement?.endDate);
  bool _busy = false;
  AppFailure? _error;

  @override
  void dispose() {
    for (final c in [_hospital, _activities, _experience, _start, _end]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.placement == null ? 'Add placement' : 'Change placement',
      ),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _hospital,
              decoration: const InputDecoration(labelText: 'Hospital'),
              textCapitalization: TextCapitalization.words,
              maxLength: Placement.maxHospital,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter the hospital' : null,
            ),
            _dateField(_start, 'Start date'),
            const SizedBox(height: 12),
            _dateField(_end, 'End date', isEnd: true),
            const SizedBox(height: 12),
            _text(
              _activities,
              'Activities to perform',
              'Enter the activities',
            ),
            _text(
              _experience,
              'Experience to gain',
              'Enter the experience to gain',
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
