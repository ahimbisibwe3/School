import 'package:material_ui/material_ui.dart';

/// One option inside a drawer section.
class DrawerEntry {
  /// A Material [IconData] or a coloured [AppIconData].
  final Object icon;
  final String label;
  final VoidCallback onTap;

  /// The screen the person is already on.
  final bool selected;

  /// How many items wait for the person; shown as a count when above zero.
  final Stream<int>? unread;

  const DrawerEntry({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.unread,
  });
}

/// Accordion section, or direct tap without [entries].
class DrawerSection {
  /// A Material [IconData] or a coloured [AppIconData].
  final Object icon;
  final String label;
  final VoidCallback? onTap;
  final List<DrawerEntry> entries;

  /// The screen the person is on belongs to this section.
  final bool selected;

  const DrawerSection({
    required this.icon,
    required this.label,
    this.onTap,
    this.entries = const [],
    this.selected = false,
  });
}

/// Action queued for a screen to [take] on open.
class DrawerActions {
  DrawerActions._();

  static String? _pending;

  static void request(String name) => _pending = name;

  /// True once if [name] was requested.
  static bool take(String name) {
    if (_pending != name) return false;
    _pending = null;
    return true;
  }
}
