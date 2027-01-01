import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/file_size_formatter.dart';
import '../../../data/models/content_item.dart';
import '../../../widgets/common/file_type_icon.dart';

/// File row with Archive, Change category and Download.
class ContentItemTile extends StatelessWidget {
  final ContentItem item;
  final VoidCallback onTap;
  final VoidCallback onArchive;
  final VoidCallback onDownload;
  final VoidCallback onChangeCategory;

  /// Only the uploader may archive a file.
  final bool canArchive;

  const ContentItemTile({super.key, 
    this.canArchive = true,
    required this.item,
    required this.onTap,
    required this.onArchive,
    required this.onDownload,
    required this.onChangeCategory,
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
        style: AppTypography.body(context).copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item.category} · '
            '${FileSizeFormatter.format(item.fileSizeBytes)} · $dateFormatted'
            '${item.topic == null ? '' : ' · ${item.topic}'}'
            '${canArchive ? ' · Yours' : ' · Another tutor'}',
            style: AppTypography.caption(context),
          ),
          if (item.description != null && item.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                item.description!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption(context).copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
      isThreeLine: item.description != null && item.description!.isNotEmpty,
      onTap: onTap,
      trailing: PopupMenuButton<_ContentAction>(
        onSelected: (action) {
          switch (action) {
            case _ContentAction.archive:
              onArchive();
            case _ContentAction.changeCategory:
              onChangeCategory();
            case _ContentAction.download:
              onDownload();
          }
        },
        itemBuilder: (context) => [
          if (canArchive)
            const PopupMenuItem(
              value: _ContentAction.archive,
              child: ListTile(
                leading: Icon(Icons.archive_outlined),
                title: Text('Archive'),
                contentPadding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          if (canArchive)
            const PopupMenuItem(
              value: _ContentAction.changeCategory,
              child: ListTile(
                leading: Icon(Icons.label_outline),
                title: Text('Change category'),
                contentPadding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          const PopupMenuItem(
            value: _ContentAction.download,
            child: ListTile(
              leading: Icon(Icons.download_outlined),
              title: Text('Download'),
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

enum _ContentAction { archive, changeCategory, download }
