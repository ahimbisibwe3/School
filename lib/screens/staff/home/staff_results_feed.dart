import 'package:material_ui/material_ui.dart';
import '../../../data/repositories/public_result_stats_repository.dart';
import '../../../widgets/common/result_figure_card.dart';

/// The latest figures the Registrar published to staff only. Hidden when there
/// are none, or when this account may not read them (a Director, for one).
class StaffResultsFeed extends StatefulWidget {
  const StaffResultsFeed({super.key});

  @override
  State<StaffResultsFeed> createState() => _StaffResultsFeedState();
}

class _StaffResultsFeedState extends State<StaffResultsFeed> {
  late final _latest =
      PublicResultStatsRepository().watchStaffPublished(limit: 1);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<(String, List<ResultFigure>)>>(
      stream: _latest,
      builder: (context, snap) {
        final latest = snap.data?.firstOrNull;
        if (snap.hasError || latest == null) return const SizedBox.shrink();
        final (semester, figures) = latest;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            leading: const Icon(Icons.bar_chart),
            title: const Text('UHPAB results, for staff'),
            subtitle: Text('Semester of $semester'),
            childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            children: [
              for (final f in figures) ResultFigureCard(figure: f),
            ],
          ),
        );
      },
    );
  }
}
