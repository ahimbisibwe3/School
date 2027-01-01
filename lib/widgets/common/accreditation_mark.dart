import 'package:material_ui/material_ui.dart';

import '../../data/repositories/school_repository.dart';

/// "UHPAB accredited", shown only while the UHPAB code is verified. Draws
/// nothing until known, or if it cannot be read.
class AccreditationMark extends StatefulWidget {
  /// For tests; defaults to the school bio.
  final Stream<bool>? verified;

  const AccreditationMark({super.key, this.verified});

  @override
  State<AccreditationMark> createState() => _AccreditationMarkState();
}

class _AccreditationMarkState extends State<AccreditationMark> {
  late final Stream<bool> _verified = widget.verified ?? _fromSchool();

  Stream<bool> _fromSchool() {
    try {
      return SchoolRepository().watchUhpabAccredited();
    } catch (_) {
      // No Firebase: no mark, and the welcome screen still opens.
      return Stream.value(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _verified,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('UHPAB accredited', style: TextStyle(color: Colors.white)),
            ],
          ),
        );
      },
    );
  }
}
