part of 'admin_students_screen.dart';

extension _StudentList on _AdminStudentsScreenState {
  /// True when no class is chosen, else only that class's students.
  bool _inClassFilter(StudentEntry e) {
    final c = _classFilter;
    if (c == null) return true;
    final s = e.student;
    return s != null &&
        s.programType == c.programType &&
        s.setNumber == c.setNumber &&
        s.year == c.year &&
        s.semester == c.semester;
  }

  Widget _buildStudentList() {
    final access = StaffAccess.of(context);
    // The list needs each student's tuition status only; the archive is read
    // only while "Show archived" is on.
    _directory ??= StudentDirectoryRepository().watch(
      access.isPrincipalLevel
          ? DirectoryViewer.principalList
          : DirectoryViewer.registrar,
      includeArchived: _showArchived,
    );
    return StreamBuilder<List<StudentEntry>>(
      stream: _directory,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppLoadingIndicator();
        }
        if (snapshot.hasError) {
          return AppErrorDisplay(
            failure: UnknownFailure(snapshot.error.toString()),
          );
        }

        // Fee records with no student record belong to the Bursar's screen.
        final all = [
          for (final e in snapshot.data ?? const <StudentEntry>[])
            if (e.student != null) e,
        ];
        final query = _query.trim();
        final shown = StudentListing.sorted(
          StudentSearch.filter(
            [
              for (final e in all)
                if ((_showArchived || e.status != StudentStatus.archived) &&
                    _inClassFilter(e))
                  e,
            ],
            query,
          ),
          _sort,
          descending: _sortDescending,
        );
        if (shown.isEmpty) {
          return _noStudents([for (final e in all) e.student!], query);
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: shown.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) =>
              _studentTile(context, shown[index].student!, shown[index]),
        );
      },
    );
  }
}
