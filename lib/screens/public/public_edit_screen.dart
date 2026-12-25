import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/staff_access.dart';
import '../../data/services/student_name_guard.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_history.dart';
import '../../widgets/common/app_error_display.dart';
import 'public_post_widgets.dart';

part 'public_edit_screen_pick_date.dart';

/// Edit own post text; pops true when saved.
class PublicEditScreen extends StatefulWidget {
  final PublicPost post;

  const PublicEditScreen({super.key, required this.post});

  @override
  State<PublicEditScreen> createState() => _PublicEditScreenState();
}

class _PublicEditScreenState extends State<PublicEditScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.post.title);
  late final _body = TextEditingController(text: widget.post.body);
  late final _media = TextEditingController(text: widget.post.mediaUrl);
  late PublicCategory _category = widget.post.category;
  late DateTime? _eventDate = widget.post.eventDate;
  bool _busy = false;
  AppFailure? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _media.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A gallery post needs files, and files cannot be added here.
    final categories = [
      for (final c in PublicCategory.values)
        if (c != PublicCategory.gallery || widget.post.attachments.isNotEmpty)
          c,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Edit post')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<PublicCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Type'),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (c) => setState(() => _category = c ?? _category),
            ),
            TextFormField(
              controller: _title,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => (v ?? '').trim().length < 3
                  ? 'Enter a title (at least 3 characters)'
                  : null,
            ),
            TextFormField(
              controller: _body,
              minLines: 4,
              maxLines: 10,
              maxLength: 5000,
              decoration: const InputDecoration(labelText: 'Details'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter some details' : null,
            ),
            if (_category == PublicCategory.event)
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickDate,
                icon: const AppIcon(AppIcons.spiralCalendar),
                label: Text(_eventDate == null
                    ? 'Pick the event date'
                    : 'Event date: ${formatPostDate(_eventDate)}'),
              ),
            TextFormField(
              controller: _media,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Video or audio link (optional)',
              ),
              validator: (v) {
                final value = (v ?? '').trim();
                return value.isEmpty ||
                        (value.startsWith('https://') && value.length <= 500)
                    ? null
                    : 'Use a link starting with https://';
              },
            ),
            if (_error != null) AppInlineError(failure: _error!),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Saving...' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
