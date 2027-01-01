part of 'student_history_screen.dart';

extension _StudentHistoryScreenStateMore on _StudentHistoryScreenState {
  Widget _body(
    BuildContext context,
    List<StudentRecord> records,
    List<MovementEntry> moves,
  ) {
    final theme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Admission numbers', style: theme.titleMedium),
        for (final r in records)
          Card(
            child: ListTile(
              title: Text(r.admissionNumber),
              subtitle: Text(
                '${r.status.label}'
                '${r.intake == null ? '' : ' · ${r.intake}'}'
                '${r.setNumber == null ? '' : ' · Set ${Intake.formatSet(r.setNumber!)}'}'
                ' · Year ${r.year}, Semester ${r.semester}'
                '${r.movedTo == null ? '' : '\nNow ${r.movedTo}'}',
              ),
              isThreeLine: r.movedTo != null,
            ),
          ),
        const SizedBox(height: 16),
        Text('Moves', style: theme.titleMedium),
        if (moves.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No moves recorded.'),
          ),
        for (final m in moves)
          Card(
            child: ListTile(
              title: Text(m.summary),
              subtitle: Text(m.reason),
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.push(
            AppRoutes.registrarDocuments,
            extra: widget.student,
          ),
          icon: const AppIcon(AppIcons.pageFacingUp),
          label: const Text('Open transcript to print'),
        ),
      ],
    );
  }
}
