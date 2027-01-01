part of 'classes_screen.dart';

/// Green when every subject has its tutors in order, amber with the count
/// still to fix.
class _StatusChip extends StatelessWidget {
  final int subjectCount;
  final int toFix;
  const _StatusChip({required this.subjectCount, required this.toFix});

  @override
  Widget build(BuildContext context) {
    final ok = subjectCount > 0 && toFix == 0;
    final color = ok ? Colors.green : Colors.amber;
    final text = subjectCount == 0
        ? 'No subjects'
        : ok
            ? 'Complete'
            : '$toFix to fix';
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: color.withValues(alpha: 0.2),
      side: BorderSide(color: color),
      label: Text(text),
    );
  }
}
