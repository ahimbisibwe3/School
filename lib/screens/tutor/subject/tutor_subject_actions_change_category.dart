part of 'tutor_subject_screen.dart';

extension _TutorSubjectActionsChangeCategory on _TutorSubjectScreenState {
  /// The uploading tutor relabels a file: suggestions or their own words.
  Future<void> _changeCategory(ContentItem item) async {
    final controller = TextEditingController(text: item.category);
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Change category'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: CategoryPicker(
                controller: controller,
                onChanged: () => setLocal(() {}),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: cleanCategory(controller.text) == null
                  ? null
                  : () => Navigator.of(ctx).pop(controller.text),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    final clean = cleanCategory(chosen);
    if (clean == null || clean == item.category || !mounted) return;
    try {
      await context.read<ContentProvider>().updateCategory(
            contentItemId: item.id,
            category: clean,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Category changed.')));
    } on AppFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not change the category: $e')),
      );
    }
  }
}
