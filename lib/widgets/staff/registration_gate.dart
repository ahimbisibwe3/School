import 'package:material_ui/material_ui.dart';
import '../../data/repositories/registration_repository.dart';
import '../common/app_loading_indicator.dart';

/// Shows [child] (a registration screen) while registration is open, and a
/// short notice once the Principal or Deputy has closed it.
class RegistrationGate extends StatefulWidget {
  final Widget child;
  const RegistrationGate({super.key, required this.child});

  @override
  State<RegistrationGate> createState() => _RegistrationGateState();
}

class _RegistrationGateState extends State<RegistrationGate> {
  late final Future<bool> _open = RegistrationRepository().fetchOpen();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _open,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: AppLoadingIndicator());
        }
        if (snapshot.data!) return widget.child;
        return Scaffold(
          appBar: AppBar(title: const Text('Registration')),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Registration is closed. Ask the Principal or Deputy to '
                'reopen it, or to add you.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      },
    );
  }
}
