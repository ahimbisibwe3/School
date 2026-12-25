import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';

import '../../data/models/topic_progress.dart';

/// One topic's name, state and bar, with an edit button when [onEdit] is set.
class ProgressRow extends StatelessWidget {
  final String name;
  final int percent;
  final VoidCallback? onEdit;

  const ProgressRow({
    super.key,
    required this.name,
    required this.percent,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(progressLabel(percent)),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: percent / 100),
        ],
      ),
      trailing: onEdit == null
          ? null
          : IconButton(
              icon: const AppIcon(AppIcons.pencil),
              tooltip: 'Mark progress',
              onPressed: onEdit,
            ),
    );
  }
}
