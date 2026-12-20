part of 'director_staff_screen.dart';

extension _DirectorStaffScreenStateTerminateTutor on _DirectorStaffScreenState {
  Future<void> _terminateTutor(TutorAccount t) async {
    final ending = await showDialog<Termination>(
      context: context,
      builder: (_) => TerminateDialog(
        name: t.name,
        consequence:
            'They lose all access. The Principal or Deputy then '
            'holds their files from the Archive.',
      ),
    );
    if (ending == null || !mounted) return;
    if (!await confirmIdentity(context)) return;
    await _run(t.id, () async {
      await _exits.terminateTutor(
        t,
        ending.reason,
        ending.note,
        holdFilesNow: false,
      );
      unawaited(AccessCleanup.cancel(t.id));
      return '${t.name} terminated.';
    });
  }

  Future<void> _reinstateTutor(TutorAccount t) async {
    if (!await confirmAction(context, 'Reinstate ${t.name}?')) return;
    await _run(t.id, () async {
      await _exits.reinstateTutor(t.id);
      return '${t.name} reinstated.';
    });
  }

  Widget _trailing(
    String id,
    List<PopupMenuEntry<String>> items,
    void Function(String) onSelected,
  ) {
    if (_busyId == id) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (items.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder: (_) => items,
    );
  }
}
