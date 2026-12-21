import 'package:material_ui/material_ui.dart';
import '../../../data/repositories/public_result_stats_repository.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/common/result_figure_card.dart';

/// Preview and publish the percentages the public sees for one semester.
class PublicFiguresScreen extends StatefulWidget {
  final String semesterKey;
  const PublicFiguresScreen({super.key, required this.semesterKey});

  @override
  State<PublicFiguresScreen> createState() => _PublicFiguresScreenState();
}

class _PublicFiguresScreenState extends State<PublicFiguresScreen> {
  final _repository = PublicResultStatsRepository();
  late final Future<List<ResultFigure>> _figures =
      _repository.compute(widget.semesterKey);
  final _chosen = <String>{'school'};
  bool _busy = false;

  Future<void> _publish(List<ResultFigure> shown) async {
    setState(() => _busy = true);
    var message = 'Public figures published.';
    try {
      await _repository.publish(widget.semesterKey, shown);
    } catch (_) {
      message = 'Could not publish. Check your connection and permissions.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Public figures')),
      body: FutureBuilder<List<ResultFigure>>(
        future: _figures,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load the results.'));
          }
          final all = snap.data;
          if (all == null) return const AppLoadingIndicator();
          final shown = [
            for (final f in all)
              if (_chosen.contains(f.kind)) f,
          ];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Percentages only, with no student information. Groups under '
                '$kMinPublicGroup are hidden.',
              ),
              for (final e in kResultBreakdowns.entries)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.value),
                  value: _chosen.contains(e.key),
                  onChanged: (v) => setState(() {
                    v == true ? _chosen.add(e.key) : _chosen.remove(e.key);
                  }),
                ),
              if (shown.isEmpty) const Text('No group is large enough to show.'),
              for (final f in shown) ResultFigureCard(figure: f),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    _busy || shown.isEmpty ? null : () => _publish(shown),
                child: const Text('Publish to the public'),
              ),
            ],
          );
        },
      ),
    );
  }
}
