part of 'category_picker.dart';

/// Category for an upload: tap a suggestion (or one this tutor used before)
/// or type any name. The text field is the single source of truth.
class CategoryPicker extends StatefulWidget {
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;

  const CategoryPicker({
    super.key,
    required this.controller,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}
