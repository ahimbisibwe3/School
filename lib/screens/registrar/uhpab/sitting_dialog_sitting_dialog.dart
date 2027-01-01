part of 'sitting_dialog.dart';

/// Records one sitting of [paperName], or corrects its mark. Returns null if
/// cancelled. [attempt] is the attempt a mark would be; null when correcting,
/// where the paper can only have a mark.
class SittingDialog extends StatefulWidget {
  final String paperName;
  final int? attempt;
  final double? currentMark;

  const SittingDialog({
    super.key,
    required this.paperName,
    this.attempt,
    this.currentMark,
  });

  @override
  State<SittingDialog> createState() => _SittingDialogState();
}
