import 'package:material_ui/material_ui.dart';
import '../../../data/repositories/public_result_stats_repository.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/common/result_figure_card.dart';

/// Preview and publish the percentages for one semester, to the public or to
/// staff only.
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
  bool _staffOnly = false;

  Future<void> _publish(List<ResultFigure> shown) async {
    setState(() => _busy = true);
    var message = _staffOnly
        ? 'Figures published to staff.'
        : 'Public figures published.';
    try {
      await (_staffOnly
          ? _repository.publishStaffOnly(widget.semesterKey, shown)
          : _repository.publish(widget.semesterKey, shown));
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
      appBar: AppBar(title: const Text('Publish figures')),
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
              const Text('Who should see these figures?'),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Public')),
                  ButtonSegment(value: true, label: Text('Staff only')),
                ],
                selected: {_staffOnly},
                onSelectionChanged:
                    _busy ? null : (s) => setState(() => _staffOnly = s.first),
              ),
              const SizedBox(height: 8),
              Text(
                _staffOnly
                    ? 'Percentages only, with no student information. Only '
                        'signed-in staff see them, on their home screen. '
                        'Groups under $kMinPublicGroup are hidden.'
                    : 'Percentages only, with no student information. Anyone '
                        'can see them, without signing in. Groups under '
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
                child: Text(_staffOnly ? 'Publish to staff' : 'Publish to the public'),
              ),
            ],
          );
        },
      ),
    );
  }
}
