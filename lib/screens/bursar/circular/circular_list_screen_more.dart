part of 'circular_list_screen.dart';

extension _CircularListScreenStateMore on _CircularListScreenState {
  Future<void> _create(List<Circular> existing) async {
    final choice = await showNewCircularDialog(
      context,
      latest: existing.isEmpty ? null : existing.first.semester,
    );
    if (choice == null || !mounted) return;
    final from = choice.copyFrom;
    final saved = await circularAction(
      context,
      () => from == null
          ? _repository.saveDraft(
              Circular(
                semester: choice.id,
                title: choice.title,
                scope: choice.scope,
                target: choice.target,
              ),
            )
          : _repository.copyFromSemester(
              from,
              choice.id,
              title: choice.title,
              scope: choice.scope,
              target: choice.target,
            ),
      done: 'Draft created.',
    );
    if (saved && mounted) {
      final set = int.tryParse(choice.target);
      if (from == null && choice.scope == CircularScope.classSet && set != null) {
        final result = await prefillSetCircular(context, choice.id, set);
        if (!mounted) return;
        final note = [
          if (result.made > 0)
            '${result.made} class ${result.made == 1 ? 'block' : 'blocks'} '
                'filled in from the set.',
          if (result.byHand.isNotEmpty)
            'No saved tuition for ${result.byHand.join(', ')}: add '
                '${result.byHand.length == 1 ? 'it' : 'them'} by hand.',
        ].join(' ');
        if (note.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(note)),
          );
        }
      }
      if (!mounted) return;
      context.push(AppRoutes.bursarCircularEdit, extra: choice.id);
    }
  }
}
