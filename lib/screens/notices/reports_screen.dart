import 'package:material_ui/material_ui.dart';

import '../../data/repositories/safety_repository.dart';

/// Open reports, for the Principal, Deputy and Directors.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _repository = SafetyRepository();
  late final _reports = _repository.watchOpenReports();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Reports')),
        body: StreamBuilder<List<ContentReport>>(
          stream: _reports,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Could not load the reports.'));
            }
            final reports = snapshot.data;
            if (reports == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (reports.isEmpty) {
              return const Center(child: Text('No open reports.'));
            }
            return ListView(
              children: [
                for (final r in reports)
                  ListTile(
                    title: Text('${r.reason} (${r.kind})'),
                    subtitle: Text([
                      r.excerpt,
                      if (r.authorName.isNotEmpty) 'Written by ${r.authorName}',
                      'Reported by ${r.byName}',
                    ].join('\n')),
                    trailing: TextButton(
                      onPressed: () => _repository.resolve(r.id),
                      child: const Text('Resolve'),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
