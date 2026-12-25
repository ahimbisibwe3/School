import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/departed_work.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/repositories/account_exit_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../held_files/held_files_list.dart';

part 'departed_tutors_screen_departed_tile.dart';
part 'departed_tutors_screen_work_panel_state.dart';
part 'departed_tutors_screen_sign_off.dart';
part 'departed_tutors_screen_work_panel_state_hand_over.dart';

/// Registrar: the work of tutors who left. Nothing is deleted when a tutor
/// leaves; this is where it is reviewed, handed on to a replacement tutor and
/// signed off. The second tab lists every held file, also those of tutors
/// whose record was cleared.
class DepartedTutorsScreen extends StatefulWidget {
  const DepartedTutorsScreen({super.key});

  @override
  State<DepartedTutorsScreen> createState() => _DepartedTutorsScreenState();
}

class _DepartedTutorsScreenState extends State<DepartedTutorsScreen> {
  final _exits = AccountExitRepository();
  late final _tutors = TutorRepository().watchAllTutors();

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Departed tutors'),
            bottom: const TabBar(
              tabs: [Tab(text: 'Tutors'), Tab(text: 'Held files')],
            ),
          ),
          body: TabBarView(
            children: [
              _tutorsList(),
              HeldFilesList(exits: _exits),
            ],
          ),
        ),
      );
}

/// Loads once, when the tile is opened.
class _WorkPanel extends StatefulWidget {
  final TutorAccount tutor;
  final AccountExitRepository exits;
  final VoidCallback onSignOff;

  const _WorkPanel({
    required this.tutor,
    required this.exits,
    required this.onSignOff,
  });

  @override
  State<_WorkPanel> createState() => _WorkPanelState();
}

