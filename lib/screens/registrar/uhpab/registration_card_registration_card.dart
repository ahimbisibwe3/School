part of 'registration_card.dart';

/// Ticks the papers UHPAB registered the student for, from a pre-filled list:
/// the papers of the student's class that can still be sat, then the carried
/// retakes. A paper left unticked is missed.
class RegistrationCard extends StatefulWidget {
  /// For example `Year 2, Semester 1`.
  final String classLabel;

  /// The pre-filled list.
  final List<RegisteredPaper> candidates;

  /// What is saved for this class, or null.
  final UhpabRegistration? saved;
  final bool canEdit;
  final bool busy;
  final Future<void> Function(List<RegisteredPaper> papers) onSave;

  const RegistrationCard({
    super.key,
    required this.classLabel,
    required this.candidates,
    required this.saved,
    required this.canEdit,
    required this.busy,
    required this.onSave,
  });

  @override
  State<RegistrationCard> createState() => _RegistrationCardState();
}
