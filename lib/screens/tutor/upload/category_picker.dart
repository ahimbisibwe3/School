import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/content_types.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/content_provider.dart';

part 'category_picker_category_picker.dart';

class _CategoryPickerState extends State<CategoryPicker> {
  List<String> _mine = const [];
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadMine();
  }

  Future<void> _loadMine() async {
    if (_requested) return;
    final uid = context.read<AuthProvider>().firebaseUser?.uid;
    if (uid == null) return;
    _requested = true;
    try {
      final used = await context.read<ContentProvider>().categoriesUsedBy(uid);
      if (mounted) setState(() => _mine = used);
    } catch (_) {
      // The suggestions still work without the tutor's own list.
    }
  }

  /// Own categories first, then the suggestions not already among them.
  List<String> get _choices {
    final seen = <String>{};
    return [
      for (final c in [..._mine, ...kSuggestedCategories])
        if (seen.add(c.toLowerCase())) c,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.controller.text.trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          maxLength: kCategoryMaxLength,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Choose below or type your own',
            border: OutlineInputBorder(),
            counterText: '',
          ),
          onChanged: (_) {
            setState(() {});
            widget.onChanged();
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in _choices)
              ChoiceChip(
                label: Text(c),
                selected: current == c.toLowerCase(),
                onSelected: widget.enabled
                    ? (_) {
                        widget.controller.text = c;
                        widget.controller.selection =
                            TextSelection.collapsed(offset: c.length);
                        setState(() {});
                        widget.onChanged();
                      }
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}
