import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/semester_end.dart';
import '../../../data/models/trash_item.dart';
import '../../../data/repositories/trash_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import 'semester_end_card.dart';

part 'trash_screen_shown.dart';
part 'trash_screen_list.dart';

/// What the Registrar deleted (students are never deleted). Restore, delete for
/// good, and set when the semester ends.
class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final _repository = TrashRepository();
  late final _items = _repository.watchAll();
  final _selected = <String>{};
  String _query = '';
  TrashKind? _kind;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TrashItem>>(
      stream: _items,
      builder: (context, snapshot) {
        final all = snapshot.data;
        final shown = all == null ? const <TrashItem>[] : _shown(all);
        final chosen = all == null ? const <TrashItem>[] : _chosen(all);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Trash'),
            actions: [
              if (all != null && all.isNotEmpty)
                IconButton(
                  tooltip: 'Empty Trash',
                  icon: const Icon(Icons.delete_sweep),
                  onPressed: _busy ? null : () => _empty(all, everything: true),
                ),
            ],
          ),
          drawer: appDrawer(context, current: 'trash'),
          body: snapshot.hasError
              ? const AppErrorDisplay(
                  failure: UnknownFailure('Could not load Trash.'),
                )
              : all == null
                  ? const AppLoadingIndicator()
                  : _list(shown, chosen),
        );
      },
    );
  }
}
