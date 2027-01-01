part of 'placement_dialog.dart';

extension _PlacementDialogStateSaveSemesterNote on _PlacementDialogState {
  /// Which dates are open, so the Registrar sees the limits before picking.
  Widget _semesterNote() {
    final calendar = _calendar;
    if (calendar == null) return const SizedBox.shrink();
    final windows = Placement.windowsOf(calendar);
    final text = windows.isEmpty
        ? 'The semester dates are not set. Set them in the Semester calendar '
            'before placing students.'
        : 'A placement must lie inside one semester: '
            '${windows.map((w) => '${w.name} ${w.start} to ${w.end}').join(', ')}.';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
