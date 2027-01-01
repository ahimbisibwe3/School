import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/student_bio_repository.dart';
import '../../../widgets/profile/photo_field.dart';

/// The official photo, printed on documents. Not the student's own.
///
/// A new or removed photo is only held here ([pending], [removed]); the
/// screen's Save writes it with the rest of the bio data, so a student with no
/// bio record yet can have a photo in the same step.
class OfficialPhoto extends StatefulWidget {
  final String bioKey;
  final String name;
  final bool canEdit;

  /// A photo picked and not saved yet.
  final Uint8List? pending;

  /// The saved photo is to be taken off on the next Save.
  final bool removed;

  /// New bytes, or null for "take it off".
  final ValueChanged<Uint8List?> onChanged;

  const OfficialPhoto({
    super.key,
    required this.bioKey,
    required this.name,
    required this.canEdit,
    required this.pending,
    required this.removed,
    required this.onChanged,
  });

  @override
  State<OfficialPhoto> createState() => _OfficialPhotoState();
}

class _OfficialPhotoState extends State<OfficialPhoto> {
  final _repository = StudentBioRepository();
  Uint8List? _saved;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final photo = await _repository.officialPhoto(widget.bioKey);
    if (mounted) {
      setState(() {
        _saved = photo;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.removed ? null : (widget.pending ?? _saved);
    final unsaved = widget.pending != null || widget.removed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Official photo (used on documents)'),
        const SizedBox(height: 8),
        if (_busy)
          const LinearProgressIndicator()
        else if (widget.canEdit) ...[
          PhotoField(
            name: widget.name,
            bytes: shown,
            onChanged: widget.onChanged,
          ),
          if (unsaved)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Saved when you press Save.',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ] else if (shown != null)
          Image.memory(shown, width: 96, height: 96)
        else
          const Text('None yet.'),
      ],
    );
  }
}
