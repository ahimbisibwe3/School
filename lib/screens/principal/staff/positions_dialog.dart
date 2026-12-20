import 'package:material_ui/material_ui.dart';
import '../../../core/constants/position_suggestions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/staff_position.dart';
import '../../../data/repositories/staff_position_repository.dart';
import '../../../widgets/common/app_error_display.dart';

part 'positions_actions.dart';
part 'positions_dialog_add_suggestion.dart';
part 'positions_dialog_lists.dart';
part 'positions_dialog_suggestions.dart';

/// The custom positions shown on the Staff screen before sign-in.
class PositionsDialog extends StatefulWidget {
  final StaffPositionRepository repository;
  const PositionsDialog({super.key, required this.repository});

  @override
  State<PositionsDialog> createState() => _PositionsDialogState();
}

class _PositionsDialogState extends State<PositionsDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  AppFailure? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Positions'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Offered to new staff under Create account. Senior titles '
              'and Tutor are not listed here.',
              style: TextStyle(fontSize: 12, color: AppColors.textMid),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: _customList(),
            ),
            _suggestions(),
            const SizedBox(height: 12),
            _addRow(),
            if (_error != null) ...[
              const SizedBox(height: 8),
              AppInlineError(failure: _error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
