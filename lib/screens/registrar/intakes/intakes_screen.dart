import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/intake.dart';
import '../../../data/repositories/intake_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import 'intake_card.dart';
import 'intake_dialogs.dart';

/// The Registrar's intakes: open a new intake, close and reopen admission to
/// it, type each series' set, and mark it UHPAB-verified. A new intake
/// restarts admission numbering (the number suggestion works per intake).
class IntakesScreen extends StatefulWidget {
  const IntakesScreen({super.key});

  @override
  State<IntakesScreen> createState() => _IntakesScreenState();
}

class _IntakesScreenState extends State<IntakesScreen> {
  final _repository = IntakeRepository();
  late final _intakes = _repository.watchAll();

  Future<void> _create() async {
    final label = await askIntakeLabel(context);
    if (label == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repository.create(label);
      messenger.showSnackBar(SnackBar(content: Text('Opened $label.')));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Intakes')),
      drawer: appDrawer(context, current: 'intakes'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('New intake'),
      ),
      body: StreamBuilder<List<Intake>>(
        stream: _intakes,
        builder: (context, snap) {
          if (snap.hasError) {
            return const AppErrorDisplay(
              failure: UnknownFailure('Could not load the intakes.'),
            );
          }
          final intakes = snap.data;
          if (intakes == null) return const AppLoadingIndicator();
          if (intakes.isEmpty) {
            return const AppEmptyState(
              icon: Icons.groups,
              title: 'No intakes',
              message: 'No intakes yet. Open one to start admitting students.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              for (final intake in intakes)
                IntakeCard(repository: _repository, intake: intake),
            ],
          );
        },
      ),
    );
  }
}
