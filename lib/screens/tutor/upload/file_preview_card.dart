import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/file_size_formatter.dart';
import '../../../widgets/common/file_type_icon.dart';

/// Chosen file with remove button.
class FilePreviewCard extends StatelessWidget {
  final String fileName;
  final String fileExtension;
  final int fileSizeBytes;
  final VoidCallback onRemove;

  const FilePreviewCard({super.key, 
    required this.fileName,
    required this.fileExtension,
    required this.fileSizeBytes,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDDDDDD)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            FileTypeIcon(fileExtension: fileExtension, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    style: AppTypography.body(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    FileSizeFormatter.format(fileSizeBytes),
                    style: AppTypography.caption(context),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: onRemove,
              tooltip: 'Remove file',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
