part of 'class_list_screen.dart';

/// The classes that exist now, found from the students and never picked: a
/// programme, a set and where that set is now, how many students and how many
/// units it has, in the same format as Academic Structure. The same list serves every screen that works on one
/// class; [onOpen] says what a tap does. The students come from the shared
/// [EnrolledStudentsProvider], so opening this loads nobody again.
class ClassListScreen extends StatefulWidget {
  final String title;
  final void Function(BuildContext context, ClassGroup group) onOpen;

  /// A drawer, for a screen that is a section of its own (Teaching progress).
  final Widget? drawer;

  /// Buttons in the app bar.
  final List<Widget>? actions;

  const ClassListScreen({
    super.key,
    required this.title,
    required this.onOpen,
    this.drawer,
    this.actions,
  });

  @override
  State<ClassListScreen> createState() => _ClassListScreenState();
}
