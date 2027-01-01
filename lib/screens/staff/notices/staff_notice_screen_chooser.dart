// ignore_for_file: invalid_use_of_protected_member
part of 'staff_notice_screen.dart';

extension _StaffNoticeScreenStateChooser on _StaffNoticeScreenState {
  List<Widget> _chooser() {
    switch (_who) {
      case _Who.classOf:
        final classes = _classes;
        if (classes.isEmpty) return [const Text('No classes yet.')];
        return [
          DropdownButtonFormField<({ProgramType programme, int year})>(
            key: const ValueKey('class'),
            initialValue: _class,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Class',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in classes)
                DropdownMenuItem(
                  value: c,
                  child: Text('${NoticeTarget.programmeLabel(c.programme)}, '
                      'year ${c.year}'),
                ),
            ],
            onChanged: _busy ? null : (c) => setState(() => _class = c),
          ),
        ];
      case _Who.setOf:
        final sets = _sets;
        if (sets.isEmpty) return [const Text('No sets have been set yet.')];
        return [
          DropdownButtonFormField<({ProgramType programme, num set})>(
            key: const ValueKey('set'),
            initialValue: _set,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Set',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final s in sets)
                DropdownMenuItem(
                  value: s,
                  child: Text('${NoticeTarget.programmeLabel(s.programme)}, '
                      'set ${NoticeTarget.setLabel(s.set)}'),
                ),
            ],
            onChanged: _busy ? null : (s) => setState(() => _set = s),
          ),
        ];
      case _Who.student:
        // Tapping opens the list; typing a name narrows it.
        return [
          DropdownMenu<NoticeTarget>(
            controller: _search,
            initialSelection: _student,
            enabled: !_busy,
            enableFilter: true,
            requestFocusOnTap: true,
            expandedInsets: EdgeInsets.zero,
            menuHeight: 320,
            label: const Text('Student'),
            leadingIcon: const AppIcon(AppIcons.magnifyingGlassTiltedLeft),
            dropdownMenuEntries: [
              for (final t
                  in _targets!.students ?? const <NoticeTarget>[])
                DropdownMenuEntry(
                  value: t,
                  label: t.name,
                  labelWidget: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name),
                      Text(
                        t.subtitle,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
            onSelected: (t) => setState(() => _student = t),
          ),
        ];
    }
  }
}
