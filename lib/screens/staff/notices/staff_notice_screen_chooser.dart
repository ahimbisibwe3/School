// ignore_for_file: invalid_use_of_protected_member
part of 'staff_notice_screen.dart';

extension _StaffNoticeScreenStateChooser on _StaffNoticeScreenState {
  List<Widget> _chooser() {
    switch (_who) {
      case _Who.classOf:
        final classes = _classes;
        if (classes.isEmpty) return [const Text('No classes yet.')];
        return [
          for (final c in classes)
            _choice(
              chosen: _class?.programme == c.programme && _class?.year == c.year,
              onTap: () => setState(() => _class = c),
              title: '${NoticeTarget.programmeLabel(c.programme)}, '
                  'year ${c.year}',
            ),
        ];
      case _Who.setOf:
        final sets = _sets;
        if (sets.isEmpty) return [const Text('No sets have been set yet.')];
        return [
          for (final s in sets)
            _choice(
              chosen: _set?.programme == s.programme && _set?.set == s.set,
              onTap: () => setState(() => _set = s),
              title: '${NoticeTarget.programmeLabel(s.programme)}, '
                  'set ${NoticeTarget.setLabel(s.set)}',
            ),
        ];
      case _Who.student:
        final query = _search.text.trim().toLowerCase();
        final matches = [
          for (final t in _targets!.students ?? const <NoticeTarget>[])
            if (query.isEmpty || t.name.toLowerCase().contains(query)) t,
        ].take(30).toList();
        return [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search a name',
              prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
            ),
          ),
          for (final t in matches)
            _choice(
              chosen: _student?.id == t.id,
              onTap: () => setState(() => _student = t),
              title: t.name,
              subtitle: t.subtitle,
            ),
          if (matches.isEmpty) const Text('No student with that name.'),
        ];
    }
  }
}
