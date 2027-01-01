part of 'new_circular_dialog.dart';

/// Asks who the circular is for (a class, a set or one student), then the
/// target and a title; offers to start from the latest circular. The id is
/// made from the date and time now, the scope and the target. Null if
/// cancelled.
Future<NewCircular?> showNewCircularDialog(
  BuildContext context, {
  String? latest,
}) async {
  // The sets the Registrar holds, offered as choices; a number can still be typed.
  final sets = await _registrarSets(context.read<EnrolledStudentsProvider>());
  final suggestedTitle = await _suggestedTitle();
  if (!context.mounted) return null;
  final title = TextEditingController(text: suggestedTitle);
  final setNumber = TextEditingController();
  StudentEntry? student;
  var scope = CircularScope.schoolClass;
  ProgramType? track;
  int? year;
  int? semester;
  var copy = latest != null;
  String? error;

  String? targetFor() {
    switch (scope) {
      case CircularScope.schoolClass:
        if (track == null || year == null || semester == null) return null;
        return CircularClass.keyFor(track!, year!, semester!);
      case CircularScope.classSet:
        final n = int.tryParse(setNumber.text.trim());
        return n == null || n < 1 ? null : '$n';
      case CircularScope.student:
        final code = student?.paymentNumber ?? '';
        return code.isEmpty ? null : code;
    }
  }

  return showDialog<NewCircular>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('New circular'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Who is it for?'),
              const SizedBox(height: 8),
              SegmentedButton<CircularScope>(
                showSelectedIcon: false,
                segments: [
                  for (final s in CircularScope.values)
                    ButtonSegment(value: s, label: Text(s.label)),
                ],
                selected: {scope},
                onSelectionChanged: (v) => setState(() {
                  scope = v.first;
                  error = null;
                }),
              ),
              const SizedBox(height: 12),
              if (scope == CircularScope.schoolClass)
                AcademicStructurePicker(
                  onChanged: (t, y, s) {
                    track = t;
                    year = y;
                    semester = s;
                  },
                ),
              if (scope == CircularScope.classSet) ...[
                if (sets.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final n in sets)
                        ChoiceChip(
                          label: Text('Set $n'),
                          selected: setNumber.text.trim() == '$n',
                          onSelected: (_) =>
                              setState(() => setNumber.text = '$n'),
                        ),
                    ],
                  ),
                TextField(
                  controller: setNumber,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Set number'),
                ),
              ],
              if (scope == CircularScope.student) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.person_search),
                  label: Text(student?.name ?? 'Choose a student'),
                  onPressed: () async {
                    final picked = await Navigator.of(context).push<StudentEntry>(
                      MaterialPageRoute(
                        builder: (_) =>
                            const BursarStudentsScreen(pickMode: true),
                      ),
                    );
                    if (picked != null) setState(() => student = picked);
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'For a special case. It is shown to this student only.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              if (latest != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start from the latest circular'),
                  subtitle: const Text('Wording and fees; not the dates.'),
                  value: copy,
                  onChanged: (v) => setState(() => copy = v),
                ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final target = targetFor();
              if (target == null) {
                setState(() => error = switch (scope) {
                      CircularScope.schoolClass =>
                        'Choose the track, year and semester.',
                      CircularScope.classSet => 'Enter the set number.',
                      CircularScope.student => 'Choose a student.',
                    });
              } else if (title.text.trim().isEmpty) {
                setState(() => error = 'Give the circular a title.');
              } else {
                Navigator.pop(context, (
                  id: Circular.newId(scope, target, DateTime.now()),
                  scope: scope,
                  target: target,
                  title: title.text.trim(),
                  copyFrom: copy ? latest : null,
                ));
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}
