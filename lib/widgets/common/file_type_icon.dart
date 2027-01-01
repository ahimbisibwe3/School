import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';

/// Icons per allowed extension; keep in step with UploadRules.
class FileTypeIcon extends StatelessWidget {
  final String fileExtension;
  final double size;

  const FileTypeIcon({
    super.key,
    required this.fileExtension,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    final ext = fileExtension.toLowerCase().replaceAll('.', '');
    final iconData = _iconFor(ext);
    return Icon(iconData.$1, size: size, color: iconData.$2);
  }

  (IconData, Color) _iconFor(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'heic':
        return (Icons.image, AppColors.accent);
      case 'pdf':
        return (Icons.picture_as_pdf, AppColors.error);
      case 'doc':
      case 'docx':
        return (Icons.description, AppColors.primary);
      case 'xls':
      case 'xlsx':
        return (Icons.table_chart, AppColors.secondary);
      default:
        return (Icons.insert_drive_file, AppColors.textMid);
    }
  }
}
