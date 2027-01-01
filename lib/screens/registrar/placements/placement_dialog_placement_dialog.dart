part of 'placement_dialog.dart';

class PlacementDialog extends StatefulWidget {
  final PlacementRepository repository;
  final String admissionNumber;

  /// The placement being changed, or null for a new one.
  final Placement? placement;

  const PlacementDialog({super.key, 
    required this.repository,
    required this.admissionNumber,
    required this.placement,
  });

  @override
  State<PlacementDialog> createState() => _PlacementDialogState();
}
