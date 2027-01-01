part of 'suspension.dart';

Suspension? _suspensionFromMap(Object? raw) {
  if (raw is! Map) return null;
  return Suspension(
    reason: raw['reason'] as String? ?? '',
    days: (raw['days'] as num?)?.toInt() ?? 0,
    returnDate: raw['returnDate'] as String? ?? '',
    accompaniedBy: raw['accompaniedBy'] as String? ?? '',
    bring: raw['bring'] as String? ?? '',
    byName: raw['byName'] as String? ?? '',
    at: (raw['at'] as Timestamp?)?.toDate(),
  );
}
