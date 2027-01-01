import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';

class SettingsSectionLabel extends StatelessWidget {
  final String text;
  const SettingsSectionLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textMid,
        letterSpacing: 0.8,
      ),
    );
  }
}
