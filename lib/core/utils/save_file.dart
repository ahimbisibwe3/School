import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

bool get _isDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// Save [bytes] where the user picks. Desktop picker only returns a path, so
/// write it here.
Future<void> saveToPhone(
  BuildContext context,
  String fileName,
  Uint8List bytes,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    var path = await FilePicker.platform
        .saveFile(fileName: fileName, bytes: bytes);
    if (path != null) {
      if (_isDesktop) {
        // Keep the extension if the user typed a name without one.
        final dot = fileName.lastIndexOf('.');
        if (dot != -1 && !path.toLowerCase().endsWith(
            fileName.substring(dot).toLowerCase())) {
          path = '$path${fileName.substring(dot)}';
        }
        await File(path).writeAsBytes(bytes, flush: true);
      }
      messenger.showSnackBar(SnackBar(content: Text('Saved $fileName')));
    }
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not save the file.')),
    );
  }
}

/// Opens a PDF in the phone's own viewer, which has the print option. Kept in
/// the temporary folder, so nothing is left to clean up.
Future<void> openToPrint(
  BuildContext context,
  String fileName,
  Uint8List bytes,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/${fileName.replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_')}');
    await file.writeAsBytes(bytes, flush: true);
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No app on this device can open PDFs.')),
      );
    }
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the file.')),
    );
  }
}
