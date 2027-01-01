import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular_class.dart';

/// Lets the Bursar pick which class's circular a student gets, from a drop
/// down list. The one the student moves up to is marked as the usual choice.
/// Null if cancelled.
Future<CircularClass?> chooseCircularClass(
  BuildContext context,
  List<CircularClass> classes, {
  required String studentName,
  CircularClass? current,
  CircularClass? usual,
}) {
  CircularClass? picked;
  for (final c in classes) {
    if (c.classKey == current?.classKey) picked = c;
  }
  return showDialog<CircularClass>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text('Class for $studentName'),
        content: SizedBox(
          width: double.maxFinite,
          child: DropdownButtonFormField<CircularClass>(
            initialValue: picked,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Class',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in classes)
                DropdownMenuItem(
                  value: c,
                  child: Text(
                    c.classKey == usual?.classKey
                        ? '${c.label} (usual)'
                        : c.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (c) => setState(() => picked = c),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed:
                picked == null ? null : () => Navigator.pop(context, picked),
            child: const Text('Choose'),
          ),
        ],
      ),
    ),
  );
}
