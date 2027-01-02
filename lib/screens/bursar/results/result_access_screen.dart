import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../data/repositories/uhpab_repository.dart';
import '../../../core/utils/admission_number.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';

part 'result_access_screen_set.dart';

/// Bursar lets unpaid students see UHPAB results.
class ResultAccessScreen extends StatefulWidget {
  const ResultAccessScreen({super.key});

  @override
  State<ResultAccessScreen> createState() => _ResultAccessScreenState();
}

class _ResultAccessScreenState extends State<ResultAccessScreen> {
  final _repository = UhpabRepository();
  final _students = StudentRepository().watchAllStudents();
  final _fees = FeeRepository().watchAllCurrent();
  late final _allowed = _repository.watchAllowed();
  String _search = '';

  /// Why results are held, or null; Worker applies the same test.
  static String? _hold(List<StudentFee> records) {
    if (records.isEmpty) return 'No fee record';
    if (records.any((f) => f.tuition <= 0)) return 'Tuition not entered';
    final owed = records.fold<int>(
      0,
      (sum, f) => sum + (f.balance > 0 ? f.balance : 0),
    );
    return owed > 0 ? 'Balance ${formatUgx(owed)}' : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UHPAB result access')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search name or admission number',
                prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),
          Expanded(
            child: _when(
              _students,
              (students) => _when(
                _fees,
                (fees) => _when(
                  _allowed,
                  (allowed) => _list(students, fees, allowed),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(
    List<StudentRecord> students,
    List<StudentFee> fees,
    Set<String> allowed,
  ) {
    final query = _search.trim().toLowerCase();
    final shown = [
      for (final s in students)
        if (s.name.toLowerCase().contains(query) ||
            s.admissionNumber.toLowerCase().contains(query))
          s,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (shown.isEmpty) return const Center(child: Text('No student matches.'));
    return ListView.separated(
      itemCount: shown.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final student = shown[i];
        final hold = _hold([
          for (final f in fees)
            if (f.admissionNumber == student.admissionNumber) f,
        ]);
        final isAllowed =
            allowed.contains(AdmissionNumber.bioKey(student.admissionNumber));
        return SwitchListTile(
          title: Text(student.name),
          subtitle: Text(
            '${student.admissionNumber}\n'
            '${hold == null ? 'Fees cleared' : '$hold · ${isAllowed ? 'Allowed by Bursar' : 'Results held'}'}',
          ),
          isThreeLine: true,
          // On means the student sees results: cleared students always do,
          // others only when the Bursar allows it despite the fees.
          value: hold == null || isAllowed,
          // Cleared rows stay enabled so they are not greyed out.
          activeTrackColor: Colors.green,
          tileColor:
              hold == null ? Colors.green.withValues(alpha: 0.15) : null,
          onChanged: (value) {
            if (hold != null) {
              _set(student, value);
              return;
            }
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(
                content: Text('Fees are cleared, so results stay on.'),
              ));
          },
        );
      },
    );
  }
}
