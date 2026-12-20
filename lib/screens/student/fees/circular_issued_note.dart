import 'package:material_ui/material_ui.dart';
import '../../../data/models/circular_view.dart';

/// Says when the circular was corrected and why. The old wording is never
/// shown; what the student holds is the corrected circular.
class CircularIssuedNote extends StatelessWidget {
  final CircularIssuedInfo issued;

  const CircularIssuedNote(this.issued, {super.key});

  static String _day(String iso) =>
      iso.length >= 10 ? iso.substring(0, 10) : iso;

  @override
  Widget build(BuildContext context) {
    if (issued.corrections.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This circular was corrected'),
            for (final c in issued.corrections)
              Text('${_day(c.at)}: ${c.reason}'),
          ],
        ),
      ),
    );
  }
}
