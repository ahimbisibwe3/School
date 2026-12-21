import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import '../../../data/models/circular_view.dart';
import 'circular_get_actions.dart';
import 'circular_issued_note.dart';
import 'circular_pay_sections.dart';
import 'circular_reminders_section.dart';
import 'circular_sections.dart';

/// One student's circular for the coming semester: the fees, how to pay, what
/// to bring and when to report. Read only; nothing is saved.
class CircularScreen extends StatelessWidget {
  final CircularView view;
  final String code;

  /// Gets the uploaded file, when the circular was given as one.
  final Future<Uint8List> Function()? fetchFile;

  const CircularScreen(
    this.view, {
    this.code = '',
    this.fetchFile,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Semester circular')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(view.title, style: style.headlineSmall),
              const SizedBox(height: 4),
              Text(
                view.issued.isFile
                    ? view.studentName
                    : '${view.studentName} · ${view.classLabel}',
              ),
              const SizedBox(height: 12),
              CircularGetActions(view, code: code, fetchFile: fetchFile),
              CircularIssuedNote(view.issued),
              CircularRemindersSection(view.reminders),
              if (view.issued.isFile)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Text(
                    'Your circular is a file from the Bursar. Download it, '
                    'or print it.',
                  ),
                )
              else ...[
              if (view.intro.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(view.intro),
              ],
              if (view.bio.isNotEmpty)
                CircularSection(title: 'Student details', children: [
                  for (final (label, value) in view.bio)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('$label: $value'),
                    ),
                ]),
              if (view.balance != null) CircularBalanceSection(view.balance!),
              if (!view.removed.contains('fees')) CircularFeeTable(view),
              if (!view.removed.contains('plan'))
                CircularPlanSection(view.plan),
              if (view.requirements.isNotEmpty)
                CircularRequirementsSection(view.requirements),
              if (!view.removed.contains('payment'))
                CircularPaySection(view.payment),
              if (view.reporting != null)
                CircularReportingSection(view.reporting!),
              if (view.closing.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(view.closing),
              ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
