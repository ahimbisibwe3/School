part of 'router_guard.dart';

String? _publicGuard(String path, AuthProvider auth) {
  if (path == AppRoutes.publicNew ||
      path == AppRoutes.publicEdit ||
      path == AppRoutes.publicHistory) {
    if (auth.isResolving) return null;
    if (!auth.canPostPublicly) return AppRoutes.publicHome;
    return null;
  }
  if (path == AppRoutes.publicLog) {
    if (auth.isResolving) return null;
    final role = auth.resolvedRole;
    final canRead = auth.isUsableStaffSession &&
        role != null &&
        role.canReadPublicLog;
    if (!canRead) return AppRoutes.publicHome;
    return null;
  }
  if (path == AppRoutes.publicReview) {
    if (auth.isResolving) return null;
    final role = auth.resolvedRole;
    final canReview =
        auth.isUsableStaffSession && role != null && role.canModeratePublic;
    if (!canReview) return AppRoutes.publicHome;
    return null;
  }
  return null;
}
