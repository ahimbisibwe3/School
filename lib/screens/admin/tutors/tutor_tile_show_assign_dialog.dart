part of 'tutor_tile.dart';

extension TutorTileShowAssignDialog on TutorTile {
  Future<void> _showAssignDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => AssignSubjectDialog(
        tutorId: tutor.id,
        tutorProvider: tutorProvider,
      ),
    );
  }
}
