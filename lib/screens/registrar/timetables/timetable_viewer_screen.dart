import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/timetable.dart';
import '../../../data/repositories/timetable_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../public/public_post_widgets.dart';
import 'zoomable_timetable_grid.dart';
import 'timetable_list_screen.dart' show trackText;

part 'timetable_viewer_screen_timetable_viewer_screen_state.dart';

/// Read-only viewer.
class TimetableViewerScreen extends StatefulWidget {
  final String timetableId;

  const TimetableViewerScreen({super.key, required this.timetableId});

  @override
  State<TimetableViewerScreen> createState() => _TimetableViewerScreenState();
}

class _Loaded extends StatelessWidget {
  final Timetable timetable;

  const _Loaded({required this.timetable});

  @override
  Widget build(BuildContext context) {
    final track = trackText(timetable);
    final meta = [
      if (timetable.academicYear.isNotEmpty) timetable.academicYear,
      if (track.isNotEmpty) track,
      if (timetable.updatedAt != null)
        'Updated ${formatPostDate(timetable.updatedAt)}',
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: Text(timetable.type.label)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(timetable.title, style: AppTypography.heading2(context)),
                if (timetable.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(timetable.subtitle,
                      style: AppTypography.bodyMuted(context)),
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(meta, style: AppTypography.caption(context)),
                ],
                if (!timetable.isPublished) ...[
                  const SizedBox(height: 8),
                  const Chip(label: Text('Draft: not yet published')),
                ],
              ],
            ),
          ),
          Expanded(child: ZoomableTimetableGrid(timetable: timetable)),
          if (timetable.footnotes.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final note in timetable.footnotes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(note, style: AppTypography.caption(context)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
