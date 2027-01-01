import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/placement.dart';
import '../../data/repositories/placement_repository.dart';

/// Shown only if there is a placement.
class PlacementTile extends StatefulWidget {
  final String admissionNumber;
  const PlacementTile({super.key, required this.admissionNumber});

  @override
  State<PlacementTile> createState() => _PlacementTileState();
}

class _PlacementTileState extends State<PlacementTile> {
  late final _placements = PlacementRepository().watch(widget.admissionNumber);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Placement>>(
      stream: _placements,
      builder: (context, snapshot) {
        if (snapshot.data?.isEmpty ?? true) return const SizedBox.shrink();
        return ListTile(
          leading: const AppIcon(AppIcons.hospital, color: AppColors.primary),
          title: const Text('My clinical placements'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.studentPlacements),
        );
      },
    );
  }
}
