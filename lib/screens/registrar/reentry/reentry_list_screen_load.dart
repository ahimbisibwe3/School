// ignore_for_file: invalid_use_of_protected_member
part of 'reentry_list_screen.dart';

extension _ReentryListScreenStateLoad on _ReentryListScreenState {
  Future<void> _load() async {
    try {
      final held = await _repository.held();
      if (mounted) {
        setState(() {
          _students = held;
          _failed = false;
        });
      }
    } on AppFailure {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open(StudentRecord student, ReentryStatus status) async {
    if (!status.canReenter) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(status.note)));
      return;
    }
    await context.push(AppRoutes.registrarReentryStudent, extra: student);
    // The student may have been placed.
    if (mounted) await _load();
  }

  Widget _list(List<StudentRecord> students, List<Intake> intakes) {
    final held = [
      for (final s in students)
        if (ReentryKind.forStatus(s.status) != null) s,
    ]..sort((a, b) => a.name.compareTo(b.name));
    if (held.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text(
            'No students are waiting for re-entry.',
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${held.length} waiting. A pushed-back student joins the next '
          'junior set once it has been entered under Intakes.',
        ),
        const SizedBox(height: 8),
        for (final s in held) _tile(s, ReentryRules.statusOf(s, intakes)),
      ],
    );
  }

  Widget _tile(StudentRecord s, ReentryStatus status) => Card(
        child: ListTile(
          title: Text('${s.name} · ${s.admissionNumber}'),
          subtitle: Text(
            '${s.status.label}'
            '${s.setNumber == null ? '' : ' · Set ${Intake.formatSet(s.setNumber!)}'}'
            '\n${status.note}',
          ),
          isThreeLine: true,
          trailing: Icon(
            status.canReenter ? Icons.chevron_right : Icons.hourglass_empty,
          ),
          onTap: () => _open(s, status),
        ),
      );
}
