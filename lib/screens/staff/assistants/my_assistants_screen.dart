import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/staff_roles.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../data/services/access_cleanup.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';

part 'my_assistants_screen_snack.dart';

/// The Registrar's or the Bursar's own assistants. The boss suspends or
/// reactivates them; terminating is the Leading Director's alone. The rules
/// re-check every write.
class MyAssistantsScreen extends StatefulWidget {
  const MyAssistantsScreen({super.key});

  @override
  State<MyAssistantsScreen> createState() => _MyAssistantsScreenState();
}

class _MyAssistantsScreenState extends State<MyAssistantsScreen> {
  final _repository = StaffRepository();
  Stream<List<StaffAccount>>? _assistants;
  String? _busyId;

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().staffAccount?.role;
    final bursar = role == UserRole.bursar;
    _assistants ??= _repository.watchAssistants(
      bursar
          ? StaffRole.bursarAssistant
          : StaffRole.registrarAssistant,
    );
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: Text(bursar ? 'My assistants' : 'My deputies'),
      ),
      drawer: appDrawer(context, current: 'assistants'),
      body: StreamBuilder<List<StaffAccount>>(
        stream: _assistants,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load. Try again.'));
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();
          final people = [
            for (final s in snapshot.data!)
              if (s.status != StaffStatus.terminated) s,
          ]..sort((a, b) => a.name.compareTo(b.name));
          if (people.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  bursar
                      ? 'You have no assistants yet. The Principal gives a '
                          'staff member the assistant role.'
                      : 'You have no Deputy Registrars yet. The Principal gives '
                          'a staff member the Deputy Registrar role.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            children: [
              for (final s in people)
                ListTile(
                  title: Text(s.name),
                  subtitle: Text(
                    '${s.positionLabel}\n${s.email}'
                    '${s.isActive ? '' : ' · Suspended'}',
                  ),
                  isThreeLine: true,
                  trailing: _busyId == s.id
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: () => _toggle(s),
                          child: Text(s.isActive ? 'Suspend' : 'Reactivate'),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}
