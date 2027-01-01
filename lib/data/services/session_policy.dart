/// How long a signed-in phone may sit unused before it signs out.
const sessionIdleLimit = Duration(hours: 1);

/// One reading of the phone's clock. [boot] changes at every restart (-1 when
/// the phone does not say) and [elapsedMs] counts up from the restart, the
/// time the phone spends asleep included.
class SessionStamp {
  final int boot;
  final int elapsedMs;

  const SessionStamp(this.boot, this.elapsedMs);
}

/// True when the person must sign in again: the phone restarted since [last],
/// or it was not used for [limit]. No [last] means nothing was recorded yet.
bool sessionExpired({
  required SessionStamp? last,
  required SessionStamp now,
  Duration limit = sessionIdleLimit,
}) {
  if (last == null) return false;
  if (last.boot != now.boot) return true;
  // The count starting over means a restart, even when the boot count is
  // not available.
  if (now.elapsedMs < last.elapsedMs) return true;
  return now.elapsedMs - last.elapsedMs >= limit.inMilliseconds;
}
