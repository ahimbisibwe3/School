import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/file_size_formatter.dart';
import '../../../data/models/content_item.dart';
import '../../../widgets/common/file_type_icon.dart';

/// Archived file row.
class ArchiveItemTile extends StatelessWidget {
  final ContentItem item;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  /// Only the uploader may restore or delete; others just see the row.
  final bool canManage;

  const ArchiveItemTile({super.key, 
    this.canManage = true,
    required this.item,
    required this.onUnarchive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormatted =
        DateFormat.yMMMd().add_jm().format(item.uploadedAt);

    return ListTile(
      leading: FileTypeIcon(fileExtension: item.fileExtension, size: 32),
      title: Text(
        item.fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.body(context),
      ),
      subtitle: Text(
        '${FileSizeFormatter.format(item.fileSizeBytes)} · $dateFormatted'
        '${canManage ? ' · Yours' : ' · Another tutor'}',
        style: AppTypography.caption(context),
      ),
      trailing: !canManage
          ? null
          : PopupMenuButton<_ArchiveAction>(
        onSelected: (action) {
          switch (action) {
            case _ArchiveAction.unarchive:
              onUnarchive();
            case _ArchiveAction.delete:
              onDelete();
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: _ArchiveAction.unarchive,
            child: ListTile(
              leading: Icon(Icons.unarchive_outlined),
              title: Text('Unarchive'),
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
          PopupMenuItem(
            value: _ArchiveAction.delete,
            child: ListTile(
              leading: Icon(Icons.delete_outline, color: AppColors.error),
              title: Text('Delete', style: TextStyle(color: AppColors.error)),
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

enum _ArchiveAction { unarchive, delete }
