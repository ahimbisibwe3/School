part of 'bursar_bulk_tuition_screen.dart';

/// One requirement being edited.
class _RequirementEdit {
  _RequirementEdit({String id = '', String name = '', String quantity = ''})
      : id = id.isEmpty ? 'r${DateTime.now().microsecondsSinceEpoch}' : id,
        name = TextEditingController(text: name),
        quantity = TextEditingController(text: quantity);
  final String id;
  final TextEditingController name;
  final TextEditingController quantity;

  /// The kind of paper chosen, when this item is reams.
  String? get paperKind => requirement.paperKind;

  /// Whether this item is reams and still needs a kind.
  bool get needsPaperKind => requirement.isReams && paperKind == null;

  CircularRequirement get requirement => CircularRequirement(
        id: id,
        name: name.text.trim(),
        quantity: quantity.text.trim(),
      );

  void dispose() {
    name.dispose();
    quantity.dispose();
  }
}
