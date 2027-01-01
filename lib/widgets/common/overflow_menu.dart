import 'package:material_ui/material_ui.dart';

/// One row of an [OverflowMenu].
class OverflowAction {
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  const OverflowAction(this.label, this.onTap, {this.enabled = true});
}

/// The 3-dot menu at the top right that holds a screen's actions, so they do
/// not crowd the top bar. Shows nothing when there are no actions.
class OverflowMenu extends StatelessWidget {
  final List<OverflowAction> actions;

  const OverflowMenu(this.actions, {super.key});

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        for (final a in actions)
          PopupMenuItem(
            value: a.onTap,
            enabled: a.enabled,
            child: Text(a.label),
          ),
      ],
    );
  }
}
