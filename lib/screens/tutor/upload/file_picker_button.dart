import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';

/// "Select File" area.
class FilePickerButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isDisabled;

  const FilePickerButton({super.key, 
    required this.onTap,
    required this.isDisabled,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isDisabled ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppColors.primaryLight.withAlpha(100),
            width: 1.5,
            strokeAlign: BorderSide.strokeAlignInside,
          ),
          borderRadius: BorderRadius.circular(12),
          color: AppColors.primary.withAlpha(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.upload_file,
              size: 40,
              color: AppColors.primaryLight.withAlpha(180),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap to select a file',
              style: TextStyle(
                color: AppColors.primaryLight,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Images, PDF, Excel, or Word — up to 95 MB',
              style: TextStyle(fontSize: 12, color: AppColors.textMid),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
