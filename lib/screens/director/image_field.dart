import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/school_bio.dart';

/// Shows a small stored picture and lets the user replace it.
class ImageField extends StatelessWidget {
  final String label;
  final Uint8List? bytes;
  final ValueChanged<Uint8List>? onPicked;

  const ImageField({
    super.key,
    required this.label,
    required this.bytes,
    required this.onPicked,
  });

  Future<void> _pick(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
      withData: true,
    );
    final data = result?.files.single.bytes;
    if (data == null) return;
    if (data.length > maxImageBytes) {
      messenger.showSnackBar(const SnackBar(
        content: Text('That picture is over 200 KB. Choose a smaller one.'),
      ));
      return;
    }
    onPicked?.call(data);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: bytes == null
              ? const Icon(Icons.image_outlined, size: 48)
              : Image.memory(bytes!, fit: BoxFit.contain),
        ),
        const SizedBox(width: 16),
        if (onPicked != null)
          Expanded(
            child: OutlinedButton(
              onPressed: () => _pick(context),
              child: Text(bytes == null ? 'Add $label' : 'Change $label'),
            ),
          ),
      ],
    );
  }
}
