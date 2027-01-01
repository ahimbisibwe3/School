part of 'drawer_accordion.dart';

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
