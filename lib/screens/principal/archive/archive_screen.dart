import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/repositories/account_exit_repository.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'archive_tile.dart';

/// Terminated people: reinstate or clear.
class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  final _exits = AccountExitRepository();
  late final _staff = StaffRepository().watchAllStaff();
  late final _tutors = TutorRepository().watchAllTutors();

  Widget _list<T>(
    Stream<List<T>> stream,
    bool Function(T) archived,
    Widget Function(T) tile,
  ) =>
      StreamBuilder<List<T>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          if (!snapshot.hasData) return const AppLoadingIndicator();
          final gone = snapshot.data!.where(archived).toList();
          if (gone.isEmpty) {
            return const Center(child: Text('Nobody here.'));
          }
          return ListView(children: [for (final item in gone) tile(item)]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final isPrincipal =
        context.watch<AuthProvider>().resolvedRole == UserRole.principal;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Archive'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Staff'), Tab(text: 'Tutors')],
          ),
        ),
        body: TabBarView(
          children: [
            _list<StaffAccount>(
              _staff,
              // A removed Director is the Directors' matter: nobody here can
              // reinstate or clear that record.
              (s) =>
                  s.status == StaffStatus.terminated &&
                  s.role != UserRole.director,
              (s) => ArchiveTile(
                key: ValueKey(s.id),
                name: s.name,
                detail: s.positionLabel,
                termination: s.termination,
                // Only the Principal acts on the Deputy's record.
                canManage:
                    s.role != UserRole.deputyPrincipal || isPrincipal,
                onClear: () => _exits.clearStaff(s.id),
              ),
            ),
            _list<TutorAccount>(
              _tutors,
              (t) => t.status == AccountStatus.terminated,
              (t) => ArchiveTile(
                key: ValueKey(t.id),
                name: t.name,
                detail: t.email,
                termination: t.termination,
                canManage: true,
                onClear: () => _exits.clearTutor(t),
                onHoldFiles: () => _exits.holdFiles(t),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
