part of 'student_draft.dart';

/// One detail about the student on his circular, such as `District: Gulu`.
class DraftBioRow {
  final String label;
  final String value;

  /// Shown on the circular. A row with no value is never shown.
  final bool on;

  const DraftBioRow({required this.label, required this.value, this.on = true});

  DraftBioRow copyWith({String? label, String? value, bool? on}) => DraftBioRow(
        label: label ?? this.label,
        value: value ?? this.value,
        on: on ?? this.on,
      );
}
