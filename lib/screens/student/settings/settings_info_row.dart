import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_typography.dart';

class SettingsInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const SettingsInfoRow({super.key, 
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: AppTypography.caption(context)),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.body(context).copyWith(color: valueColor),
            ),
          ),
        ],
      ),
    );
  }
}
