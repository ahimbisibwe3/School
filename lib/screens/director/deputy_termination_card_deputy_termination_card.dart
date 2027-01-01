part of 'deputy_termination_card.dart';

/// The Deputy on the Principal page. The Leading Director
/// proposes a termination, every Director approves, then the Leading
/// Director completes it. No replacement is named.
class DeputyTerminationCard extends StatefulWidget {
  final StaffAccount? deputy;
  final List<String> directors;
  final StaffAccount? me;
  final bool leading;

  const DeputyTerminationCard({
    super.key,
    required this.deputy,
    required this.directors,
    required this.me,
    required this.leading,
  });

  @override
  State<DeputyTerminationCard> createState() => _DeputyTerminationCardState();
}
