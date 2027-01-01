part of 'staff_terminations_card.dart';

/// Terminations waiting for every Director's approval: the Registrar and the
/// Bursar, or (with [forDirectors]) a Director. Every Director approves; the
/// Leading Director then completes it or cancels it.
class StaffTerminationsCard extends StatefulWidget {
  /// Used to show names.
  final List<StaffAccount> people;
  final StaffAccount? me;
  final bool leading;
  final bool forDirectors;

  const StaffTerminationsCard({
    super.key,
    required this.people,
    required this.me,
    required this.leading,
    required this.forDirectors,
  });

  @override
  State<StaffTerminationsCard> createState() => _StaffTerminationsCardState();
}
