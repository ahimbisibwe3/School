import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_dates.dart';
import '../../../data/repositories/circular_repository.dart';
import 'class_dates_card.dart';

part 'circular_dates_screen_classes.dart';

/// The reporting date and time of each class in a semester's circular. The
/// Registrar and assistants set these, also after the circular is published,
/// because dates move. An assistant's change waits for the Registrar while
/// Auto-verify is off.
class CircularDatesScreen extends StatefulWidget {
  const CircularDatesScreen({super.key});

  @override
  State<CircularDatesScreen> createState() => _CircularDatesScreenState();
}

class _CircularDatesScreenState extends State<CircularDatesScreen> {
  final _repository = CircularRepository();
  late final _circulars = _repository.watchAll();
  String? _semester;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Circular dates')),
      body: StreamBuilder<List<Circular>>(
        stream: _circulars,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load the circulars.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          if (all.isEmpty) {
            return const Center(
              child: Text('The Bursar has not made a circular yet.'),
            );
          }
          // Newest first; stay on the chosen one if it is still there.
          final chosen = all.any((c) => c.semester == _semester)
              ? _semester!
              : all.first.semester;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  initialValue: chosen,
                  decoration: const InputDecoration(labelText: 'Circular'),
                  items: [
                    for (final c in all)
                      DropdownMenuItem(
                        value: c.semester,
                        child: Text('${c.title} (${c.scope.label}: ${c.target})'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _semester = v),
                ),
              ),
              Expanded(
                child: _Classes(
                  key: ValueKey(chosen),
                  semester: chosen,
                  repository: _repository,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
