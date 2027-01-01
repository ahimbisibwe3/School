import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../common/app_icon.dart';
import 'package:intl/intl.dart';

import '../../data/services/auth_service.dart';
import '../../data/services/device_access_api.dart';
import 'device_access_flow.dart';
import '../forms/password_reveal.dart';

part 'device_access_tiles_devices_sheet_state.dart';
part 'device_access_tiles_change_code.dart';
part 'device_access_tiles_ask_password.dart';

/// Settings entries for staff, directors and tutors: change the access code
/// and see or remove remembered devices.
class DeviceAccessTiles extends StatelessWidget {
  const DeviceAccessTiles({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.password),
          title: const Text('Change access code'),
          subtitle: const Text('Needs your password or Google again'),
          onTap: () => _changeCode(context),
        ),
        ListTile(
          leading: const Icon(Icons.devices),
          title: const Text('My devices'),
          subtitle: const Text('Devices remembered for your account'),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => const _DevicesSheet(),
          ),
        ),
      ],
    );
  }
}

class _DevicesSheet extends StatefulWidget {
  const _DevicesSheet();

  @override
  State<_DevicesSheet> createState() => _DevicesSheetState();
}

