import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'admission_detail_screen.dart';
import 'open_student.dart';
import 'admission_report_screen.dart';

part 'admissions_screen_reload.dart';

/// The Registrar and assistants: applications from the Public Space, newest
/// first, filtered by intake and searched by name or reference.
class AdmissionsScreen extends StatefulWidget {
  const AdmissionsScreen({super.key});

  @override
  State<AdmissionsScreen> createState() => _AdmissionsScreenState();
}

class _AdmissionsScreenState extends State<AdmissionsScreen> {
  final _api = AdmissionApi();
  late Future<List<AdmissionRecord>> _records = _api.applications();
  String? _intake;
  String? _stage;
  String _query = '';
  List<AdmissionRecord> _loaded = const [];

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Admission applications'),
          actions: [
            IconButton(
              tooltip: 'Report',
              icon: const AppIcon(AppIcons.barChart),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdmissionReportScreen(records: _loaded),
                ),
              ),
            ),
          ],
        ),
        body: FutureBuilder<List<AdmissionRecord>>(
          future: _records,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const AppLoadingIndicator();
            }
            if (snapshot.hasError) {
              final error = snapshot.error;
              return AppErrorDisplay(
                failure: error is AppFailure
                    ? error
                    : UnknownFailure(error.toString()),
                onRetry: _reload,
              );
            }
            final all = snapshot.data!;
            _loaded = all;
            if (all.isEmpty) {
              return const AppEmptyState(
                icon: Icons.assignment_ind,
                title: 'No applications',
                message: 'Applications sent from the Public Space appear here.',
              );
            }
            return _list(all);
          },
        ),
      );
}
