part of 'staff_home_screen.dart';

extension _StaffHomeUnfinishedChildren on _StaffHomeScreenState {
  List<Widget> _unfinishedChildren(BuildContext context, StaffAccess access) {
    // Nothing at all unless something is unfinished: no heading, no spinner.
    return [
      FutureBuilder<_Unfinished>(
        future: _future,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (data == null || data.isEmpty) return const SizedBox.shrink();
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
