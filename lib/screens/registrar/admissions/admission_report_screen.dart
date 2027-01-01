import 'package:material_ui/material_ui.dart';

import '../../../data/models/admission.dart';
import '../../../data/models/admission_report.dart';

/// Applied, admitted and application fees per intake, from the list the
/// Registrar already has.
class AdmissionReportScreen extends StatelessWidget {
  final List<AdmissionRecord> records;

  const AdmissionReportScreen({super.key, required this.records});

  static String _ugx(int n) => 'UGX ${n.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      )}';

  @override
  Widget build(BuildContext context) {
    final rows = admissionReport(records);
    final choices = firstChoices(records);
    final style = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Admission report')),
      body: SafeArea(
        child: records.isEmpty
            ? const Center(child: Text('No applications yet.'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final r in rows)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.intake, style: style.titleMedium),
                            const SizedBox(height: 8),
                            _line('Applied', '${r.applied}'),
                            _line('Admitted',
                                '${r.admitted} (${r.admittedPercent}%)'),
                            _line('Interviewed', '${r.interviewed}'),
                            _line('Contacted', '${r.contacted}'),
                            _line('New, not yet handled', '${r.newlyArrived}'),
                            _line('Rejected', '${r.rejected}'),
                            const Divider(),
                            _line('Fees confirmed',
                                '${r.feesConfirmed} (${_ugx(r.feesCollected)})'),
                            _line('Fees waiting for the Bursar',
                                '${r.feesWaiting}'),
                          ],
                        ),
                      ),
                    ),
                  if (choices.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('First-choice programme', style: style.titleMedium),
                    const SizedBox(height: 4),
                    for (final c in choices) _line(c.programme, '${c.count}'),
                  ],
                ],
              ),
      ),
    );
  }

  static Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
