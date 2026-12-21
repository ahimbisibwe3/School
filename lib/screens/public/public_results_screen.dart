import 'package:material_ui/material_ui.dart';
import '../../data/repositories/public_result_stats_repository.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/common/result_figure_card.dart';
import '../classwork/classwork_list_screen.dart';

/// UHPAB pass percentages, open without sign-in.
class PublicResultsScreen extends StatefulWidget {
  const PublicResultsScreen({super.key});

  @override
  State<PublicResultsScreen> createState() => _PublicResultsScreenState();
}

class _PublicResultsScreenState extends State<PublicResultsScreen> {
  late final _published = PublicResultStatsRepository().watchPublished();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('UHPAB results'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ClassworkListScreen(public: true),
              ),
            ),
            child: const Text('Classwork'),
          ),
        ],
      ),
      body: StreamBuilder<List<(String, List<ResultFigure>)>>(
        stream: _published,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load the results.'));
          }
          final semesters = snap.data;
          if (semesters == null) return const AppLoadingIndicator();
          if (semesters.isEmpty) {
            return const Center(child: Text('Nothing published yet.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final (key, figures) in semesters) ...[
                Text(
                  'Semester starting $key',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final f in figures) ResultFigureCard(figure: f),
                const SizedBox(height: 16),
              ],
            ],
          );
        },
      ),
    );
  }
}
