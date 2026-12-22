import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/student_account_api.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'classwork_defaults.dart';
import 'classwork_marks_screen.dart';
import 'classwork_text.dart';

/// One subject's classwork. The assigned tutor edits; the office only views.
class SubjectClassworkScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  const SubjectClassworkScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<SubjectClassworkScreen> createState() => _SubjectClassworkScreenState();
}

class _SubjectClassworkScreenState extends State<SubjectClassworkScreen> {
  final _api = StudentAccountApi();
  late Future<Map<String, dynamic>> _data = _load();

  Future<Map<String, dynamic>> _load() =>
      _api.classworkForSubject(widget.subjectId);

  void _reload() {
    if (!mounted) return;
    setState(() {
      _data = _load();
    });
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _create() async {
    // Starts from the subject's latest classwork; both boxes can be changed.
    var start = (title: '', outOf: '');
    try {
      final data = await _data;
      start = nextClassworkDefaults(
        (data['items'] as List).cast<Map<String, dynamic>>(),
      );
    } catch (_) {
      // The list could not be read: the boxes start empty.
    }
    if (!mounted) return;
    final titleBox = TextEditingController(text: start.title);
    final outOfBox = TextEditingController(text: start.outOf);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New classwork'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleBox,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: outOfBox,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Marked out of'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Notify class'),
          ),
        ],
      ),
    );
    final title = titleBox.text;
    final outOf = outOfBox.text;
    titleBox.dispose();
    outOfBox.dispose();
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await _api.classworkChange({
        'action': 'create',
        'subjectId': widget.subjectId,
        'title': title,
        'outOf': int.tryParse(outOf.trim()) ?? 0,
      });
      if (result['pushFailed'] == true) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Saved. The phone alert could not be sent.'),
          ),
        );
      }
      _reload();
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, snap) {
        final data = snap.data;
        final canEdit = data?['canEdit'] == true;
        return Scaffold(
          appBar: AppBar(title: Text(widget.subjectName)),
          floatingActionButton: canEdit
              ? FloatingActionButton.extended(
                  onPressed: _create,
                  icon: const Icon(Icons.add),
                  label: const Text('New classwork'),
                )
              : null,
          body: _body(snap, data, canEdit),
        );
      },
    );
  }

  Widget _body(
    AsyncSnapshot<Map<String, dynamic>> snap,
    Map<String, dynamic>? data,
    bool canEdit,
  ) {
    if (snap.hasError) {
      return const Center(child: Text('Could not load the classwork.'));
    }
    if (data == null || snap.connectionState == ConnectionState.waiting) {
      return const AppLoadingIndicator();
    }
    final items = (data['items'] as List).cast<Map<String, dynamic>>();
    final students = (data['students'] as List).cast<Map<String, dynamic>>();
    if (items.isEmpty) return const Center(child: Text('No classwork yet.'));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        for (final item in items)
          Card(
            child: ListTile(
              title: Text(item['title'] as String),
              subtitle: Text(
                [
                  'Out of ${item['outOf']}',
                  item['published'] == true ? 'Published' : 'Not published',
                  if (performanceText(item['performance']) case final text?)
                    text,
                ].join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ClassworkMarksScreen(
                      item: item,
                      students: students,
                      canEdit: canEdit,
                    ),
                  ),
                );
                _reload();
              },
            ),
          ),
      ],
    );
  }
}
