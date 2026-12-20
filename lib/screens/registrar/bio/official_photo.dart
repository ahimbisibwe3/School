import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../widgets/profile/photo_field.dart';

/// The official photo, printed on documents. Not the student's own.
class OfficialPhoto extends StatefulWidget {
  final String bioKey;
  final String name;
  final bool canEdit;

  const OfficialPhoto({
    super.key,
    required this.bioKey,
    required this.name,
    required this.canEdit,
  });

  @override
  State<OfficialPhoto> createState() => _OfficialPhotoState();
}

class _OfficialPhotoState extends State<OfficialPhoto> {
  final _repository = StudentBioRepository();
  Uint8List? _photo;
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
        _photo = photo;
        _busy = false;
      });
    }
  }

  Future<void> _save(Uint8List? bytes) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _repository.saveOfficialPhoto(widget.bioKey, bytes);
      await _load();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Official photo (used on documents)'),
        const SizedBox(height: 8),
        if (_busy)
          const LinearProgressIndicator()
        else if (widget.canEdit)
          PhotoField(name: widget.name, bytes: photo, onChanged: _save)
        else if (photo != null)
          Image.memory(photo, width: 96, height: 96)
        else
          const Text('None yet.'),
      ],
    );
  }
}
