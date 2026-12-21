// ignore_for_file: invalid_use_of_protected_member

part of 'admin_structure_screen.dart';

extension _StructureLists on _AdminStructureScreenState {
  Widget _buildSubjectList() {
    final track = _selectedTrack;
    if (track == null) {
      return const AppEmptyState(
        icon: Icons.account_tree_outlined,
        title: 'Select a track',
        message: 'Choose a track above to see its existing subjects.',
      );
    }

    return StreamBuilder<List<Subject>>(
      key: ValueKey(track),
      stream: _subjects,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppLoadingIndicator();
        }
        if (snapshot.hasError) {
          return AppErrorDisplay(
            failure: UnknownFailure(snapshot.error.toString()),
          );
        }

        final subjects = _visibleSubjects(snapshot.data);

        final missing = _missingUnits(track, snapshot.data);

        // The Registrar and his assistants edit. The Principal and Deputy view.
        // Deleting goes through the Trash, so stays the Registrar's.
        final canEdit = StaffAccess.of(context).canEditStructure;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canEdit && missing.isNotEmpty) ..._buildStandardUnits(missing),
            if (subjects.isEmpty && missing.isEmpty)
              const AppEmptyState(
                icon: Icons.inbox_outlined,
                title: 'No subjects yet',
                message: 'Subjects created for this track will appear here.',
              ),
            if (subjects.isNotEmpty) _heading('Subjects added'),
            for (final subject in subjects)
            ...[
              _subjectTile(context, subject, canEdit),
              if (StaffAccess.of(context).canAssignTutors)
                SubjectTutors(key: ValueKey(subject.id), subject: subject),
            ],
          ],
        );
      },
    );
  }
}
