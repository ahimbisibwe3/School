part of 'device_access_tiles.dart';

class _DevicesSheetState extends State<_DevicesSheet> {
  final _api = DeviceAccessApi();
  late Future<List<RememberedDevice>> _devices = _api.devices();

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  void _reload() => setState(() => _devices = _api.devices());

  Future<void> _remove(RememberedDevice device) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this device?'),
        content: Text(
          device.current
              ? 'This is the device you are using. After removing it you will '
                  'need your access code to use it again once registration is closed.'
              : 'It will need your access code to be used again once registration is closed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.removeDevice(device.id);
      if (mounted) _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(DeviceAccessFlow.messageFor(e))));
    }
  }

  Future<void> _rememberThis() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await DeviceAccessFlow.rememberThisDevice(context, _api);
      if (mounted) _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(DeviceAccessFlow.messageFor(e))));
    }
  }

  String _when(DateTime? date) =>
      date == null ? '' : DateFormat('d MMM yyyy').format(date.toLocal());

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: FutureBuilder<List<RememberedDevice>>(
          future: _devices,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(DeviceAccessFlow.messageFor(snapshot.error!)),
              );
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final devices = snapshot.data!;
            return ListView(
              shrinkWrap: true,
              children: [
                const ListTile(title: Text('My devices')),
                if (devices.isEmpty)
                  const ListTile(title: Text('No devices are remembered yet.')),
                for (final device in devices)
                  ListTile(
                    leading: const AppIcon(AppIcons.mobilePhone),
                    title: Text(device.current ? '${device.name} (this device)' : device.name),
                    subtitle: Text('Added ${_when(device.createdAt)}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Remove',
                      onPressed: () => _remove(device),
                    ),
                  ),
                if (!devices.any((d) => d.current))
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: const Text('Remember this device'),
                    onTap: _rememberThis,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
