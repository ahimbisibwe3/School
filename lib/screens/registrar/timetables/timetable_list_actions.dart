// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'timetable_list_screen.dart';

extension _TimetableListActions on _TimetableListBodyState {
  Future<List<Timetable>> _load() async {
    switch (widget.mode) {
      case TimetableListMode.registrar:
      case TimetableListMode.principal:
        return _repository.fetchAll();
      case TimetableListMode.student:
        final student = context.read<StudentProvider>().currentStudent;
        final all = await _repository.fetchPublished(
          audiences: const [
            TimetableAudience.students,
            TimetableAudience.everyone,
          ],
        );
        return student == null
            ? all
            : all.where((t) => matchesStudent(t, student)).toList();
      case TimetableListMode.staff:
        return _repository.fetchPublished(
          audiences: TimetableAudience.values,
        );
      case TimetableListMode.everyone:
        return _repository.fetchPublished(
          audiences: const [TimetableAudience.everyone],
        );
    }
  }

  Future<void> _create() async {
    final template = await showModalBottomSheet<TimetableTemplate>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Start from a template',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            for (final t in TimetableTemplate.values)
              ListTile(
                leading: Icon(t.icon, color: AppColors.primary),
                title: Text(t.label),
                subtitle: Text(t.description),
                onTap: () => Navigator.of(ctx).pop(t),
              ),
          ],
        ),
      ),
    );
    if (template == null || !mounted) return;

    try {
      final id = await _repository.create(buildTemplate(template));
      if (!mounted) return;
      await context.push(AppRoutes.registrarTimetableEdit(id));
      if (mounted) _refresh();
    } on AppFailure catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _duplicate(Timetable t) async {
    setState(() => _busyId = t.id);
    try {
      final full = await _repository.get(t.id);
      if (full != null) {
        await _repository.create(full.copyWith(title: 'Copy of ${full.title}'));
        _snack('Duplicated as a draft.');
        await _refresh();
      }
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}
