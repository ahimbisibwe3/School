import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/placement.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/placement_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/placement/placement_card.dart';
import 'placement_dialog.dart';

part 'placements_screen_admission_number.dart';

/// Clinical placements; Registrar edits.
class PlacementsScreen extends StatefulWidget {
  final StudentRecord student;
  const PlacementsScreen({super.key, required this.student});

  @override
  State<PlacementsScreen> createState() => _PlacementsScreenState();
}

class _PlacementsScreenState extends State<PlacementsScreen> {
  final _repository = PlacementRepository();
  late final _placements = _repository.watch(_admissionNumber);
  late final bool _canEdit =
      context.read<AuthProvider>().hasRegistrarDuty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clinical placements')),
      floatingActionButton: _canEdit
          ? FloatingActionButton.extended(
              onPressed: _edit,
              icon: const Icon(Icons.add),
              label: const Text('Add placement'),
            )
          : null,
      body: StreamBuilder<List<Placement>>(
        stream: _placements,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: CourseworkFailure(
                'Could not load the placements. Check your connection and '
                'permissions.',
              ),
            );
          }
          final placements = snapshot.data;
          if (placements == null) return const AppLoadingIndicator();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              Text(
                '${widget.student.name} · $_admissionNumber',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (placements.isEmpty) const Text('No placements recorded.'),
              for (final p in placements)
                PlacementCard(
                  placement: p,
                  menu: _canEdit
                      ? PopupMenuButton<String>(
                          onSelected: (choice) =>
                              choice == 'edit' ? _edit(p) : _delete(p),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Change')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        )
                      : null,
                ),
            ],
          );
        },
      ),
    );
  }
}
