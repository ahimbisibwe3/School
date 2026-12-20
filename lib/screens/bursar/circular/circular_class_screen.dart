import 'package:material_ui/material_ui.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../widgets/forms/academic_structure_picker.dart';
import 'circular_action.dart';
import 'class_draft.dart';
import 'pair_row.dart';

part 'circular_class_actions.dart';
part 'circular_class_chooser.dart';
part 'circular_class_sections.dart';

/// What the class screen needs: the circular, the block (null for a new
/// class), the other blocks to copy from, and whether it can be edited.
class CircularClassArgs {
  final String semester;
  final CircularClass? block;
  final List<CircularClass> all;
  final bool editable;

  const CircularClassArgs({
    required this.semester,
    required this.block,
    required this.all,
    required this.editable,
  });
}

/// One class's fee lines, payment plan and requirements, with a live total.
class CircularClassScreen extends StatefulWidget {
  final CircularClassArgs args;

  const CircularClassScreen({super.key, required this.args});

  @override
  State<CircularClassScreen> createState() => _CircularClassScreenState();
}

class _CircularClassScreenState extends State<CircularClassScreen> {
  final _repository = CircularRepository();
  late final ClassDraft _draft = ClassDraft(widget.args.block);
  late ProgramType? _type = widget.args.block?.programType;
  late int? _year = widget.args.block?.year;
  late int? _semester = widget.args.block?.semester;
  bool _busy = false;

  bool get _isNew => widget.args.block == null;
  bool get _canEdit => widget.args.editable && !_busy;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.block?.label ?? 'New class'),
        actions: [
          if (widget.args.editable && !_isNew)
            IconButton(
              tooltip: 'Remove this class',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isNew) ..._chooser(),
          TextField(
            controller: _draft.label,
            enabled: _canEdit,
            decoration: const InputDecoration(
              labelText: 'Heading on the circular',
              hintText: 'DNE/DME (1:2)',
            ),
          ),
          const SizedBox(height: 16),
          ..._lines(context),
          const SizedBox(height: 16),
          ..._plan(context),
          const SizedBox(height: 16),
          ..._requirements(context),
          if (widget.args.editable) ...[
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _canEdit ? _save : null,
              child: const Text('Save class'),
            ),
          ],
        ],
      ),
    );
  }
}
