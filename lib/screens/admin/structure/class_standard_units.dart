import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/course_catalogue.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/structure_repository.dart';
import 'name_dialog.dart';

/// The catalogue units this semester of a programme does not have yet, ticked
/// by default; the Registrar can rename one before adding.
class ClassStandardUnits extends StatefulWidget {
  final ProgramType track;
  final int year;
  final int semester;

  /// Every subject of the programme, so a moved unit is not offered again.
  final List<Subject> subjects;

  const ClassStandardUnits({
    super.key,
    required this.track,
    required this.year,
    required this.semester,
    required this.subjects,
  });

  @override
  State<ClassStandardUnits> createState() => _ClassStandardUnitsState();
}

class _ClassStandardUnitsState extends State<ClassStandardUnits> {
  final _repository = StructureRepository();
  final Map<String, String> _renamed = {};
  final Set<String> _skipped = {};
  bool _adding = false;

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _add(Map<CourseUnit, String> units) async {
    setState(() => _adding = true);
    try {
      await _repository.addStandardSubjects(
        programType: widget.track,
        year: widget.year,
        semester: widget.semester,
        units: units,
      );
      if (mounted) _say('Added ${units.length} subjects.');
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
    } catch (_) {
      if (mounted) _say('Could not add the subjects. Check your connection.');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = [for (final s in widget.subjects) (id: s.id, name: s.name)];
    final missing = [
      for (final unit
          in standardUnits(widget.track, widget.year, widget.semester))
        if (!hasUnit(widget.track, unit, all)) unit,
    ];
    if (missing.isEmpty) return const SizedBox.shrink();
    final chosen = {
      for (final unit in missing)
        if (!_skipped.contains(unit.code))
          unit: _renamed[unit.code] ?? unit.subjectName,
    };
    return ExpansionTile(
      title: Text('Standard course units (${missing.length} to add)'),
      children: [
        for (final unit in missing)
          CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            value: !_skipped.contains(unit.code),
            onChanged: _adding
                ? null
                : (ticked) => setState(() {
                      ticked == true
                          ? _skipped.remove(unit.code)
                          : _skipped.add(unit.code);
                    }),
            title: Text(_renamed[unit.code] ?? unit.subjectName),
            secondary: IconButton(
              icon: const AppIcon(AppIcons.pencil),
              tooltip: 'Change before adding',
              onPressed: _adding
                  ? null
                  : () async {
                      final name = await showDialog<String>(
                        context: context,
                        builder: (_) => NameDialog(
                          _renamed[unit.code] ?? unit.subjectName,
                        ),
                      );
                      if (name != null && mounted) {
                        setState(() => _renamed[unit.code] = name);
                      }
                    },
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: FilledButton.icon(
            onPressed: _adding || chosen.isEmpty ? null : () => _add(chosen),
            icon: const Icon(Icons.playlist_add_check),
            label: Text('Add selected subjects (${chosen.length})'),
          ),
        ),
      ],
    );
  }
}
