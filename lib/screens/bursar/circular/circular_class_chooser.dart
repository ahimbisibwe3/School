// ignore_for_file: invalid_use_of_protected_member
part of 'circular_class_screen.dart';

extension _CircularClassChooser on _CircularClassScreenState {
  List<Widget> _chooser() => [
    AcademicStructurePicker(
      key: ValueKey(_pickerGen),
      initialTrack: _type,
      initialYear: _year,
      initialSemester: _semester,
      onChanged: (type, year, semester) => setState(() {
        _type = type;
        _year = year;
        _semester = semester;
        if (type != null && year != null && semester != null) {
          _draft.label.text = CircularClass.defaultLabel(type, year, semester);
        }
      }),
    ),
    _copyFrom(),
    const SizedBox(height: 12),
  ];

  Widget _copyFrom() {
    final others = widget.args.all;
    if (others.isEmpty || _type == null) return const SizedBox.shrink();
    return DropdownButtonFormField<CircularClass>(
      decoration: const InputDecoration(
        labelText: 'Copy fees from another class',
      ),
      items: [
        for (final b in others)
          DropdownMenuItem(value: b, child: Text(b.label)),
      ],
      onChanged: (b) => setState(() {
        final copy = b!.copiedTo(_type!, _year!, _semester!);
        _draft.fill(copy);
      }),
    );
  }
}
