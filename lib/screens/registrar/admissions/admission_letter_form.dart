import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

part 'admission_letter_form_admission_letter_controllers.dart';

/// What the applicant will read once admitted. The requirements and school
/// information start from the Registrar's saved wording and can be changed
/// for this applicant.
class AdmissionLetterForm extends StatelessWidget {
  final AdmissionLetterControllers controllers;
  final bool enabled;

  /// False once the requirements come from the Bursar's class setup.
  final bool showRequirements;

  const AdmissionLetterForm({
    super.key,
    required this.controllers,
    this.enabled = true,
    this.showRequirements = true,
  });

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final first = now.subtract(const Duration(days: 30));
    final last = now.add(const Duration(days: 730));
    var initial = DateTime.tryParse(controllers.startDate.text.trim()) ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null) return;
    final month = picked.month.toString().padLeft(2, '0');
    final day = picked.day.toString().padLeft(2, '0');
    controllers.startDate.text = '${picked.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Admission letter',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: controllers.semester,
            enabled: enabled,
            decoration: const InputDecoration(labelText: 'Semester'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controllers.className,
            enabled: enabled,
            decoration: const InputDecoration(labelText: 'Class'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controllers.startDate,
            enabled: enabled,
            readOnly: true,
            onTap: () => _pickDate(context),
            decoration: const InputDecoration(
              labelText: 'Starting date',
              suffixIcon: AppIcon(AppIcons.spiralCalendar),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controllers.subjects,
            enabled: enabled,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Subjects to study (one on each line)',
            ),
          ),
          if (showRequirements) ...[
            const SizedBox(height: 12),
            TextField(
              controller: controllers.requirements,
              enabled: enabled,
              minLines: 3,
              maxLines: 10,
              maxLength: 2000,
              decoration: const InputDecoration(labelText: 'Requirements'),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: controllers.schoolInfo,
            enabled: enabled,
            minLines: 3,
            maxLines: 10,
            maxLength: 2000,
            decoration:
                const InputDecoration(labelText: 'Other school information'),
          ),
        ],
      );
}
