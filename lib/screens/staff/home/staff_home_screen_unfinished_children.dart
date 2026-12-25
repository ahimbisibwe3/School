part of 'staff_home_screen.dart';

extension _StaffHomeUnfinishedChildren on _StaffHomeScreenState {
  List<Widget> _unfinishedChildren(BuildContext context, StaffAccess access) {
    return [
      Text('Unfinished', style: AppTypography.heading3(context)),
      const SizedBox(height: 8),
      FutureBuilder<_Unfinished>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final data = snapshot.data ?? const _Unfinished([], 0);
          if (data.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Nothing unfinished. You are all caught up.',
                style: AppTypography.bodyMuted(context),
              ),
            );
          }
          return Column(
            children: [
              if (data.pendingPosts > 0)
                Card(
                  child: ListTile(
                    leading: const AppIcon(AppIcons.checkBoxWithCheck,
                        color: AppColors.primary),
                    title: Text(
                      data.pendingPosts == 1
                          ? '1 tutor post waiting for review'
                          : '${data.pendingPosts} tutor posts waiting for review',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(AppRoutes.publicReview),
                  ),
                ),
              for (final draft in data.drafts)
                Card(
                  child: ListTile(
                    leading: Icon(draft.type.icon,
                        color: AppColors.primary),
                    title: Text(draft.title),
                    subtitle: Text(
                      'Draft${draft.updatedAt == null ? '' : ' · updated ${formatPostDate(draft.updatedAt)}'}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(
                      // Registrar edits; others view.
                      access.isRegistrar
                          ? AppRoutes.registrarTimetableEdit(draft.id)
                          : AppRoutes.timetableView(draft.id),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ];
  }
}
