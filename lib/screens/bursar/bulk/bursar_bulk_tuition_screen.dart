import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/academic_structure_picker.dart';

part 'bursar_bulk_tuition_actions.dart';
part 'bursar_bulk_tuition_actions_confirm.dart';
part 'bursar_bulk_tuition_screen_has_class.dart';

/// Save class tuition, then apply to existing records after confirming.
class BursarBulkTuitionScreen extends StatefulWidget {
  const BursarBulkTuitionScreen({super.key});

  @override
  State<BursarBulkTuitionScreen> createState() =>
      _BursarBulkTuitionScreenState();
}

class _BursarBulkTuitionScreenState extends State<BursarBulkTuitionScreen> {
  final _repository = FeeRepository();
  final _formKey = GlobalKey<FormState>();
  final _tuition = TextEditingController();
  ProgramType? _track;
  int? _year;
  int? _semester;
  String? _note;
  AppFailure? _error;
  bool _busy = false;

  /// What is saved for the chosen class, null if nothing is.
  int? _saved;

  /// Whether the amount can be typed in.
  bool _editing = true;

  /// False when the saved tuition of the chosen class could not be loaded.
  bool _loaded = true;

  /// Counts class changes, so that a slow load cannot replace a newer one.
  int _load = 0;

  @override
  void dispose() {
    _tuition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class tuition')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Locked while working, so a result cannot land on another class.
              IgnorePointer(
                ignoring: _busy,
                child: AcademicStructurePicker(onChanged: _chooseClass),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tuition,
                readOnly: !_editing,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Semester tuition (UGX)',
                  helperText: !_editing
                      ? 'Saved: ${formatUgx(_saved!)}'
                      : _saved != null
                          ? 'Changing ${formatUgx(_saved!)}'
                          : null,
                ),
                validator: (v) => (parseUgx(v ?? '') ?? 0) > 0
                    ? null
                    : 'Enter the tuition in shillings',
              ),
              if (_error != null) AppInlineError(failure: _error!),
              if (_note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_note!),
                ),
              const SizedBox(height: 20),
              if (_busy)
                const LinearProgressIndicator()
              else if (!_loaded)
                OutlinedButton(
                  onPressed: () => _chooseClass(_track, _year, _semester),
                  child: const Text('Try again'),
                )
              else if (_editing) ...[
                FilledButton(onPressed: _save, child: const Text('Save')),
                if (_saved != null)
                  TextButton(
                    onPressed: _cancelEdit,
                    child: const Text('Cancel'),
                  ),
              ] else ...[
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _editing = true;
                    _note = null;
                    _error = null;
                  }),
                  icon: const AppIcon(AppIcons.pencil),
                  label: const Text('Edit'),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _review,
                  child: const Text('Review change'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
