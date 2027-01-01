import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/repositories/student_photo_repository.dart';
import '../../../widgets/profile/photo_field.dart';

/// The student's own photo: saved at once, no approval.
class StudentPhotoCard extends StatefulWidget {
  final String admissionKey;
  final String name;

  const StudentPhotoCard({
    super.key,
    required this.admissionKey,
    required this.name,
  });

  @override
  State<StudentPhotoCard> createState() => _StudentPhotoCardState();
}

class _StudentPhotoCardState extends State<StudentPhotoCard> {
  final _repository = StudentPhotoRepository();
  StudentPhoto? _photo;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final photo = await _repository.load(widget.admissionKey);
      if (mounted) setState(() => _photo = photo);
    } catch (_) {
      // Offline: the card stays hidden rather than offering to overwrite.
    }
  }

  Future<void> _save(Uint8List? bytes) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _repository.saveOwn(widget.admissionKey, bytes);
      await _load();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    if (photo == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (photo.removed) ...[
              const Text('Your photo was removed. Please add another.'),
              const SizedBox(height: 8),
            ],
            AbsorbPointer(
              absorbing: _busy,
              child: PhotoField(
                name: widget.name,
                bytes: photo.bytes,
                onChanged: _save,
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
