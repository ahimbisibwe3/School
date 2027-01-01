import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the school's privacy notice, hosted by the app's own Firebase
/// project (hosting/privacy.html).
class PrivacyTile extends StatelessWidget {
  const PrivacyTile({super.key});

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final project = Firebase.app().options.projectId;
    final url = Uri.https('$project.web.app', '/privacy.html');
    var opened = false;
    try {
      opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text('Open $url in a browser.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
        leading: const Icon(Icons.privacy_tip_outlined),
        title: const Text('Privacy notice'),
        trailing: const Icon(Icons.open_in_new),
        onTap: () => _open(context),
      );
}
