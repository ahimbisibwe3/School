part of 'device_access_api.dart';

class RememberedDevice {
  final String id;
  final String name;
  final String platform;
  final DateTime? createdAt;
  final DateTime? lastSeenAt;
  final bool current;

  const RememberedDevice({
    required this.id,
    required this.name,
    required this.platform,
    required this.createdAt,
    required this.lastSeenAt,
    required this.current,
  });

  factory RememberedDevice.fromJson(Map<String, dynamic> json) =>
      RememberedDevice(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Device',
        platform: (json['platform'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? ''),
        lastSeenAt: DateTime.tryParse((json['lastSeenAt'] as String?) ?? ''),
        current: json['current'] == true,
      );
}
