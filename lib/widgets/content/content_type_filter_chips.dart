import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/content_item.dart';
import '../../providers/content_provider.dart';

/// "All" plus one chip for each category used by the subject's files.
class ContentTypeFilterChips extends StatelessWidget {
  final String subjectId;
  final String? activeCategory;
  final ValueChanged<String?> onCategoryChanged;

  const ContentTypeFilterChips({
    super.key,
    required this.subjectId,
    required this.activeCategory,
    required this.onCategoryChanged,
  });

  /// True when [item] is filed under [category] (ignoring case).
  static bool matches(ContentItem item, String? category) =>
      category == null ||
      item.category.toLowerCase() == category.toLowerCase();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ContentItem>>(
      stream: context.read<ContentProvider>().watchMainList(subjectId),
      builder: (context, snapshot) {
        // One chip per category, ignoring case, in alphabetical order.
        final byKey = <String, String>{};
        for (final i in snapshot.data ?? const <ContentItem>[]) {
          byKey.putIfAbsent(i.category.toLowerCase(), () => i.category);
        }
        final categories = byKey.values.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              _FilterChip(
                label: 'All',
                isActive: activeCategory == null,
                onTap: () => onCategoryChanged(null),
              ),
              const SizedBox(width: 6),
              ...categories.map((c) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _FilterChip(
                      label: c,
                      isActive: activeCategory?.toLowerCase() ==
                          c.toLowerCase(),
                      onTap: () => onCategoryChanged(c),
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: isActive,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary.withAlpha(30),
      labelStyle: TextStyle(
        color: isActive ? AppColors.primary : AppColors.textMid,
        fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: isActive ? AppColors.primary : const Color(0xFFDDDDDD),
      ),
    );
  }
}
