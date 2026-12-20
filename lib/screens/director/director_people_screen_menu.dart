part of 'director_people_screen.dart';

extension _DirectorPeopleScreenStateMenu on _DirectorPeopleScreenState {
  Widget _menu(StaffAccount s) => PopupMenuButton<String>(
        onSelected: (choice) => switch (choice) {
          'resend' => _resend(s.email),
          'handOver' => _handOver(s),
          'code' => issueAccessCodeFor(context, uid: s.id, name: s.name),
          _ => _remove(s),
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'resend', child: Text('Resend invite')),
          if (s.role == UserRole.director && s.isActive) ...const [
            PopupMenuItem(value: 'handOver', child: Text('Hand over leading')),
            PopupMenuItem(value: 'remove', child: Text('Remove Director')),
          ],
          // The Leading Director issues codes for the other Directors.
          if (s.role == UserRole.director &&
              s.isActive &&
              !s.isLeadingDirector &&
              (context.read<AuthProvider>().staffAccount?.isLeadingDirector ??
                  false))
            const PopupMenuItem(value: 'code', child: Text('New access code')),
        ],
      );
}
