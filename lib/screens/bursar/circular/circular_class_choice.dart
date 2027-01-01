import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular_class.dart';

/// Lets the Bursar pick which class's circular a student gets. The one the
/// student moves up to is marked as the usual choice. Null if cancelled.
Future<CircularClass?> chooseCircularClass(
  BuildContext context,
  List<CircularClass> classes, {
  required String studentName,
  CircularClass? current,
  CircularClass? usual,
}) => showDialog<CircularClass>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text('Class for $studentName'),
    children: [
      for (final c in classes)
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, c),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              c.classKey == current?.classKey
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(c.label),
            subtitle: c.classKey == usual?.classKey
                ? const Text('Usual for this student')
                : null,
          ),
        ),
    ],
  ),
);
