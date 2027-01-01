import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/uhpab.dart';
import '../../data/repositories/uhpab_repository.dart';
import '../../data/services/storage_service.dart';

/// Download and open. [admissionNumber] is whose document it is; the viewer's
/// own sign-in decides access on the Worker.
Future<void> openResultDocument(
  BuildContext context,
  String admissionNumber,
  UhpabDocument document,
) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Opening...')));
  try {
    final folder = await getTemporaryDirectory();
    final file = await StorageService().downloadForOffline(
      storagePath: UhpabRepository.pathOf(admissionNumber, document),
      localPath: '${folder.path}/${document.id}_${document.name}',
    );
    final result = await OpenFilex.open(file.path);
    messenger.hideCurrentSnackBar();
    if (result.type != ResultType.done) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No app on this device can open this file.')),
      );
    }
  } on AppFailure catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.message)));
  }
}
