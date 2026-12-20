import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../data/models/circular.dart';
import '../../../data/repositories/circular_repository.dart';
import 'circular_action.dart';
import 'new_circular_dialog.dart';

/// Every semester's circular, newest first. Published ones are kept for good.
class CircularListScreen extends StatefulWidget {
  const CircularListScreen({super.key});

  @override
  State<CircularListScreen> createState() => _CircularListScreenState();
}

class _CircularListScreenState extends State<CircularListScreen> {
  final _repository = CircularRepository();
  late final Stream<List<Circular>> _circulars = _repository.watchAll();

  Future<void> _create(List<Circular> existing) async {
    final choice = await showNewCircularDialog(
      context,
      latest: existing.isEmpty ? null : existing.first.semester,
      taken: {for (final c in existing) c.semester},
    );
    if (choice == null || !mounted) return;
    final from = choice.copyFrom;
    final saved = await circularAction(
      context,
      () => from == null
          ? _repository.saveDraft(
              Circular(semester: choice.semester, title: choice.title),
            )
          : _repository.copyFromSemester(
              from,
              choice.semester,
              title: choice.title,
            ),
      done: 'Draft created.',
    );
    if (saved && mounted) {
      context.push(AppRoutes.bursarCircularEdit, extra: choice.semester);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Circular>>(
      stream: _circulars,
      builder: (context, snapshot) {
        final circulars = snapshot.data ?? const <Circular>[];
        return Scaffold(
          appBar: AppBar(title: const Text('Circulars')),
          floatingActionButton: snapshot.hasData
              ? FloatingActionButton.extended(
                  onPressed: () => _create(circulars),
                  icon: const Icon(Icons.add),
                  label: const Text('New circular'),
                )
              : null,
          body: snapshot.hasError
              ? const Center(child: Text('Could not load the circulars.'))
              : !snapshot.hasData
              ? const Center(child: CircularProgressIndicator())
              : circulars.isEmpty
              ? const Center(child: Text('No circulars yet.'))
              : ListView(
                  children: [for (final c in circulars) _tile(context, c)],
                ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, Circular c) => ListTile(
    title: Text(c.title),
    subtitle: Text('Semester starting ${c.semester}'),
    trailing: Chip(label: Text(c.isDraft ? 'Draft' : 'Published')),
    onTap: () => context.push(AppRoutes.bursarCircularEdit, extra: c.semester),
  );
}
