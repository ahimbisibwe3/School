part of 'timetable_grid.dart';

extension TimetableGridHeaderBox on TimetableGrid {
  Widget _headerBox({
    required String text,
    required double width,
    required double height,
    required bool highlighted,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: highlighted ? const Color(0xFFCFE0E6) : const Color(0xFFEDEDED),
          border: Border.all(color: Colors.black26, width: 0.5),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      ),
    );
  }
}
