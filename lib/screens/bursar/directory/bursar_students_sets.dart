// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_students_screen.dart';

extension _BursarSetList on _BursarStudentsScreenState {
  /// The first screen: every set, with what it still owes.
  Widget _setList(BuildContext context, List<StudentEntry> all) {
    final groups = StudentListing.groupBySets(all);
    final tiles = <Widget>[];
    ProgramSeries? lastSeries;
    for (final group in groups) {
      if (group.key.series != lastSeries || tiles.isEmpty) {
        lastSeries = group.key.series;
        tiles.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            lastSeries?.label ?? 'Not in a set',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ));
      }
      tiles.add(_setTile(context, group));
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: tiles,
    );
  }

  Widget _setTile(BuildContext context, SetGroup group) {
    final owed = group.owed();
    final open = group.notCleared();
    final classes = group.classes.keys
        .map((t) => kTrackDefinitions[t]!.label.split(' – ').last)
        .toSet()
        .join(' · ');
    final title = group.key.setNumber == null
        ? 'No set'
        : 'Set ${SetKey.numberText(group.key.setNumber!)}';
    return ListTile(
      title: Text(title),
      subtitle: Text(
        '${group.count} students${classes.isEmpty ? '' : ' · $classes'}\n'
        'Owed ${formatUgx(owed)} · $open not cleared',
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openSet(group.key),
    );
  }
}
