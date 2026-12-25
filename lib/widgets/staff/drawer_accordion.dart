import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import 'drawer_models.dart';

/// One section open at a time.
class DrawerAccordion extends StatefulWidget {
  final List<DrawerSection> sections;

  /// The label of the section that starts open.
  final String? initiallyOpen;

  /// Runs an option's action (the drawer closes it first).
  final void Function(VoidCallback action) onAct;

  /// Rows shown after the sections.
  final List<Widget> footer;

  const DrawerAccordion({
    super.key,
    required this.sections,
    this.initiallyOpen,
    required this.onAct,
    this.footer = const [],
  });

  @override
  State<DrawerAccordion> createState() => _DrawerAccordionState();
}

class _DrawerAccordionState extends State<DrawerAccordion> {
  String? _open;

  @override
  void initState() {
    super.initState();
    _open = widget.initiallyOpen;
  }

  void _toggle(String label) {
    setState(() => _open = _open == label ? null : label);
  }

  List<Widget> _section(DrawerSection s) {
    if (s.entries.isEmpty) {
      return [
        ListTile(
          leading: AppIcon(s.icon),
          title: Text(s.label),
          selected: s.selected,
          onTap: s.onTap == null ? null : () => widget.onAct(s.onTap!),
        ),
      ];
    }
    final isOpen = _open == s.label;
    return [
      ListTile(
        leading: AppIcon(s.icon),
        title: Text(s.label),
        selected: isOpen || s.selected,
        trailing: AnimatedRotation(
          turns: isOpen ? 0.5 : 0,
          duration: const Duration(milliseconds: 200),
          child: const Icon(Icons.expand_more),
        ),
        onTap: () => _toggle(s.label),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: isOpen
            ? Column(
                children: [
                  for (final e in s.entries)
                    ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.only(left: 40, right: 16),
                      leading: AppIcon(e.icon, size: 22),
                      title: Text(e.label),
                      trailing: e.unread == null
                          ? null
                          : StreamBuilder<int>(
                              stream: e.unread,
                              builder: (context, snapshot) {
                                final count = snapshot.data ?? 0;
                                return count == 0
                                    ? const SizedBox.shrink()
                                    : CircleAvatar(
                                        radius: 11,
                                        child: Text(
                                          '$count',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      );
                              },
                            ),
                      selected: e.selected,
                      onTap: () => widget.onAct(e.onTap),
                    ),
                ],
              )
            : const SizedBox(width: double.infinity),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final s in widget.sections) ..._section(s),
        ...widget.footer,
      ],
    );
  }
}
