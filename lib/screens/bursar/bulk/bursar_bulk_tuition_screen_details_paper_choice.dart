// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionDetailsPaperChoice on _BursarBulkTuitionScreenState {
  /// Reams come in two kinds. The Bursar taps one and it is saved with the
  /// class, so it stays until he taps the other.
  Widget _paperChoice(_RequirementEdit item) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Kind of paper:'),
            for (final kind in CircularRequirement.paperKinds)
              ChoiceChip(
                label: Text(kind),
                selected: item.paperKind == kind,
                onSelected: _busy
                    ? null
                    : (_) => setState(() => item.name.text =
                        CircularRequirement.reamsNamed(kind)),
              ),
          ],
        ),
      );
}
