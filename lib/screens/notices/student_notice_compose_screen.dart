import 'package:material_ui/material_ui.dart';

import '../../core/constants/academic_structure.dart';
import '../../core/errors/app_failure.dart';
import '../../data/services/student_account_api.dart';

part 'student_notice_compose_screen_send.dart';

/// Director or Principal: a notice to all students or chosen groups.
class StudentNoticeComposeScreen extends StatefulWidget {
  const StudentNoticeComposeScreen({super.key});

  @override
  State<StudentNoticeComposeScreen> createState() =>
      _StudentNoticeComposeScreenState();
}

class _StudentNoticeComposeScreenState
    extends State<StudentNoticeComposeScreen> {
  final _api = StudentAccountApi();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _programmes = <ProgramType>{};
  final _years = <int>{};
  // Kept for retries, so one notice is never sent twice.
  final _requestId = 'sn_${DateTime.now().microsecondsSinceEpoch}';
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notice to students')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          TextField(
            controller: _body,
            maxLength: 1000,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
          const Text('Choose groups, or leave all unselected for every student.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final p in ProgramType.values)
                _chip(_programmes, p, _label(p.name)),
            ],
          ),
          const Divider(),
          Wrap(
            spacing: 8,
            children: [
              for (final y in const [1, 2, 3]) _chip(_years, y, 'Year $y'),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _busy ? null : _send,
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  /// `certificateNursing` to `Certificate Nursing`.
  static String _label(String name) {
    final spaced = name.replaceAllMapped(
      RegExp('[A-Z]'),
      (m) => ' ${m[0]}',
    );
    return spaced[0].toUpperCase() + spaced.substring(1);
  }
}
