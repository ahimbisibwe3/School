import 'package:material_ui/material_ui.dart';
import '../../data/repositories/public_result_stats_repository.dart';

/// One group's percentages, as the public sees them.
class ResultFigureCard extends StatelessWidget {
  final ResultFigure figure;
  const ResultFigureCard({super.key, required this.figure});

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(figure.label),
          subtitle: Text(
            'Passed all papers ${figure.passed}% · '
            'Failed a paper ${figure.failed}% · '
            'Missed a paper ${figure.missed}%',
          ),
        ),
      );
}
