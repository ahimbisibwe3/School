part of 'archive_screen.dart';

extension _ArchiveScreenStateTiles on _ArchiveScreenState {
  Widget _staffTile(StaffAccount s, bool isPrincipal) => ArchiveTile(
        key: ValueKey(s.id),
        name: s.name,
        detail: s.positionLabel,
        termination: s.termination,
        // Only the Principal acts on the Deputy's record.
        canManage: s.role != UserRole.deputyPrincipal || isPrincipal,
        onClear: () => _exits.clearStaff(s.id),
      );

  Widget _tutorTile(TutorAccount t) => ArchiveTile(
        key: ValueKey(t.id),
        name: t.name,
        detail: t.email,
        termination: t.termination,
        canManage: true,
        onClear: () => _exits.clearTutor(t),
        onHoldFiles: () => _exits.holdFiles(t),
      );
}
