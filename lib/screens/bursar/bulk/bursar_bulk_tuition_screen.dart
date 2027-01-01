import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/circular_requirement.dart';
import '../../../data/models/class_setup.dart';
import '../../../data/models/fee_line.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/class_history_button.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'bursar_bulk_tuition_actions.dart';
part 'bursar_bulk_tuition_actions_confirm.dart';
part 'bursar_bulk_tuition_screen_details.dart';
part 'bursar_bulk_tuition_screen_has_class.dart';
part 'bursar_bulk_tuition_screen_requirement_edit.dart';
part 'bursar_bulk_tuition_screen_is_intake_class.dart';
part 'bursar_bulk_tuition_screen_details_paper_choice.dart';
part 'bursar_bulk_tuition_screen_has_class_more.dart';

/// Set a class's fee lines, requirements and auto-confirm, then apply the
/// tuition to existing records after confirming.
class BursarBulkTuitionScreen extends StatefulWidget {
  const BursarBulkTuitionScreen({super.key});

  @override
  State<BursarBulkTuitionScreen> createState() =>
      _BursarBulkTuitionScreenState();
}

/// One fee line being edited.
class _LineEdit {
  _LineEdit({String name = '', int? amount})
      : name = TextEditingController(text: name),
        amount = TextEditingController(text: amount?.toString() ?? '');
  final TextEditingController name;
  final TextEditingController amount;

  FeeLine get line =>
      FeeLine(name: name.text.trim(), amount: parseUgx(amount.text) ?? 0);

  void dispose() {
    name.dispose();
    amount.dispose();
  }
}

class _BursarBulkTuitionScreenState extends State<BursarBulkTuitionScreen> {
  final _repository = FeeRepository();
  final _lines = <_LineEdit>[];
  final _requirements = <_RequirementEdit>[];
  final _newItems = <_RequirementEdit>[];

  ProgramType? _track;
  int? _year;
  int? _semester;
  String? _note;
  AppFailure? _error;
  bool _busy = false;
  bool _autoConfirm = false;

  /// The saved total for the chosen class, null if nothing is saved.
  int? _saved;

  /// Whether the lines and items can be typed in.
  bool _editing = true;

  /// False when the saved details of the chosen class could not be loaded.
  bool _loaded = true;

  /// Counts class changes, so that a slow load cannot replace a newer one.
  int _load = 0;

  @override
  void dispose() {
    _clearEdits();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class tuition')),
      body: SingleChildScrollView(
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
            if (_hasClass && _loaded) ..._details(context),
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
            ] else if (_hasClass) ...[
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  _editing = true;
                  _note = null;
                  _error = null;
                }),
                icon: const AppIcon(AppIcons.pencil),
                label: const Text('Edit'),
              ),
              ClassHistoryButton(
                load: () =>
                    _repository.classSetupHistory(_track!, _year!, _semester!),
              ),
              // Applying a class's tuition to its students stays with the
              // Bursar; an assistant may save the setup.
              if (StaffAccess.of(context).isBursar) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _review,
                  child: const Text('Review change'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
