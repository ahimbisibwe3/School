import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/file_size_formatter.dart';
import '../../../data/models/content_item.dart';
import '../../../widgets/common/file_type_icon.dart';

class ContentItemTile extends StatelessWidget {
  final ContentItem item;
  final VoidCallback onTap;

  /// Asks a question about this file.
  final VoidCallback? onAsk;

  const ContentItemTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onAsk,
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
            '${FileSizeFormatter.format(item.fileSizeBytes)} · $dateFormatted'
            '${item.topic == null ? '' : ' · ${item.topic}'}',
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
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onAsk != null)
            IconButton(
              icon: const AppIcon(AppIcons.faq, size: 20),
              tooltip: 'Ask a question',
              onPressed: onAsk,
            ),
          const Icon(Icons.download_outlined, size: 20),
        ],
      ),
    );
  }
}
