import 'package:material_ui/material_ui.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/repositories/tutor_repository.dart';

/// Picks an active tutor assigned to a subject. Returns the tutor's id.
class HandOverDialog extends StatefulWidget {
  final String subjectId;

  /// The file's topic, if any: only tutors who cover it can be picked.
  final String? topic;

  const HandOverDialog({super.key, required this.subjectId, this.topic});

  @override
  State<HandOverDialog> createState() => _HandOverDialogState();
}

class _HandOverDialogState extends State<HandOverDialog> {
  late final Future<List<TutorAccount>> _tutors = _load();

  Future<List<TutorAccount>> _load() async {
    final repository = TutorRepository();
    final ids =
        await repository.tutorIdsCovering(widget.subjectId, widget.topic);
    final found = await Future.wait(ids.map(repository.getTutorById));
    return [
      for (final tutor in found)
        if (tutor != null && tutor.isActive) tutor,
    ];
  }

  @override
  Widget build(BuildContext context) => SimpleDialog(
        title: const Text('Hand over to'),
        children: [
          FutureBuilder<List<TutorAccount>>(
            future: _tutors,
            builder: (context, snapshot) {
              final tutors = snapshot.data;
              if (snapshot.hasError || (tutors != null && tutors.isEmpty)) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    snapshot.hasError
                        ? 'Could not load the tutors.'
                        : 'No active tutor is assigned to this subject. '
                            'Assign one first.',
                  ),
                );
              }
              if (tutors == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return Column(
                children: [
                  for (final tutor in tutors)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, tutor.id),
                      child: Text('${tutor.name} (${tutor.email})'),
                    ),
                ],
              );
            },
          ),
        ],
      );
}
