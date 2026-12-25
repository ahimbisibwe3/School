import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/circular_issue_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/balance_suggestion.dart';
import '../../../data/models/circular.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_class_for.dart';
import '../../../data/models/carried_balance.dart';
import '../../../data/models/circular_issue.dart';
import '../../../data/models/give_preview.dart';
import '../../../data/models/student_draft.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/circular_earlier.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/services/circular_file_service.dart';
import 'circular_action.dart';
import 'circular_class_choice.dart';
import 'circular_give_check_screen.dart';
import 'circular_issue_row.dart';
import 'circular_reason_dialog.dart';
import 'student_bio_values.dart';
import 'student_draft_screen.dart';

part 'circular_issue_actions.dart';

/// Gives each student his own circular, built from his class or uploaded as
/// a picture or file (such as one typed in Word). Once given it is his: it
/// is corrected, never deleted, and every correction is logged.
class CircularIssueScreen extends StatefulWidget {
  final String semester;

  const CircularIssueScreen({super.key, required this.semester});

  @override
  State<CircularIssueScreen> createState() => _CircularIssueScreenState();
}

class _CircularIssueScreenState extends State<CircularIssueScreen> {
  final _repository = CircularRepository();
  final _files = CircularFileService();
  late final _fees = FeeRepository().watchAll();
  late final _classes = _repository.watchClasses(widget.semester);
  late final _issued = _repository.watchIssued(widget.semester);
  String _query = '';
  bool _busy = false;

  /// The class the Bursar chose for a student on this screen, by payment
  /// code. It only counts once the circular is given or corrected.
  final _chosen = <String, String>{};

  CircularClass? _byKey(String? key, List<CircularClass> classes) {
    for (final c in classes) {
      if (c.classKey == key) return c;
    }
    return null;
  }

  /// The class the student moves up to, else the one he is in.
  CircularClass? _usualFor(StudentFee fee, List<CircularClass> classes) {
    for (final key in circularKeysFor(
      fee.programType,
      fee.year,
      fee.semester,
    )) {
      final c = _byKey(key, classes);
      if (c != null) return c;
    }
    return null;
  }

  /// The Bursar's choice, else the class already given, else the usual one.
  CircularClass? _blockFor(
    StudentFee fee,
    List<CircularClass> classes, [
    CircularIssue? issue,
  ]) =>
      _byKey(_chosen[fee.paymentNumber], classes) ??
      _byKey(issue?.classKey, classes) ??
      _usualFor(fee, classes);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<StudentFee>>(
    stream: _fees,
    builder: (context, fees) => StreamBuilder<List<CircularClass>>(
      stream: _classes,
      builder: (context, classes) => StreamBuilder<Map<String, CircularIssue>>(
        stream: _issued,
        builder: (context, issued) => Scaffold(
          appBar: AppBar(title: const Text('Give circulars')),
          body: !fees.hasData || !classes.hasData || !issued.hasData
              ? const Center(child: CircularProgressIndicator())
              : _list(fees.data!, classes.data!, issued.data!),
        ),
      ),
    ),
  );

  Widget _list(
    List<StudentFee> fees,
    List<CircularClass> classes,
    Map<String, CircularIssue> issued,
  ) {
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final f in fees)
        if (q.isEmpty ||
            f.name.toLowerCase().contains(q) ||
            f.paymentNumber.toLowerCase().contains(q))
          f,
    ];
    final waiting = [
      for (final f in fees)
        if (issued[f.paymentNumber] == null && _blockFor(f, classes) != null) f,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${issued.length} given, ${waiting.length} still to give'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy || waiting.isEmpty
                    ? null
                    : () => _giveAll(waiting, classes, fees),
                icon: const Icon(Icons.send),
                label: const Text('Give all who have not got it'),
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search name or payment code',
                  prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final f in shown)
                CircularIssueRow(
                  fee: f,
                  issue: issued[f.paymentNumber],
                  hasBlock:
                      _blockFor(f, classes, issued[f.paymentNumber]) != null,
                  classLabel: _blockFor(
                    f,
                    classes,
                    issued[f.paymentNumber],
                  )?.label,
                  busy: _busy,
                  onAct: (a) => _act(
                    a,
                    f,
                    _blockFor(f, classes, issued[f.paymentNumber]),
                    issued[f.paymentNumber],
                    classes,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
