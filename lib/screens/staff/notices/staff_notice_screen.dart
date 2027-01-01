import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/upload_rules.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/notice_target.dart';
import '../../../data/services/student_account_api.dart';

part 'staff_notice_screen_load.dart';
part 'staff_notice_screen_send.dart';
part 'staff_notice_screen_chooser.dart';

/// A custom-position staff member (chaplain, askari, matron...) sends a
/// notice to a class, a set or one student. It is typed or a file. They see
/// student names and class/set only.
class StaffNoticeScreen extends StatefulWidget {
  /// Opened from a student's Documents tab: the notice goes to that one
  /// student only. There is no Class/Set choice, and if the student cannot be
  /// found an error is shown instead of falling back to a class.
  final String? presetStudentId;
  const StaffNoticeScreen({super.key, this.presetStudentId});

  @override
  State<StaffNoticeScreen> createState() => _StaffNoticeScreenState();
}

enum _Who { classOf, setOf, student }

class _StaffNoticeScreenState extends State<StaffNoticeScreen> {
  final _api = StudentAccountApi();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _search = TextEditingController();
  // Kept for retries, so one notice is never sent twice.
  final _requestId = 'sn_${DateTime.now().microsecondsSinceEpoch}';

  NoticeTargets? _targets;
  AppFailure? _loadError;
  _Who _who = _Who.classOf;
  ({ProgramType programme, int year})? _class;
  ({ProgramType programme, num set})? _set;
  NoticeTarget? _student;
  bool _withFile = false;
  PlatformFile? _file;
  DateTime? _date;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Typing over a chosen name drops the choice, so a notice never goes to a
    // student other than the one shown.
    _search.addListener(() {
      if (_student != null &&
          !_studentOnly &&
          _search.text != _student!.name) {
        setState(() => _student = null);
      }
    });
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _search.dispose();
    _api.close();
    super.dispose();
  }

  /// Programme and year of the classes with students, in order.
  List<({ProgramType programme, int year})> get _classes {
    final list = [...?_targets?.classes]
      ..sort((a, b) => a.programme.index != b.programme.index
          ? a.programme.index.compareTo(b.programme.index)
          : a.year.compareTo(b.year));
    return list;
  }

  List<({ProgramType programme, num set})> get _sets {
    final list = [...?_targets?.sets]
      ..sort((a, b) => a.programme.index != b.programme.index
          ? a.programme.index.compareTo(b.programme.index)
          : a.set.compareTo(b.set));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notice to students')),
      body: _targets == null || (_studentOnly && _student == null)
          ? Center(
              child: _loadError == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_loadError!.message),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (StaffAccess.of(context).isNurse)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Health notices to a class or a set must not name a '
                        'student or say who is ill. Write to one student '
                        'alone about that student.',
                      ),
                    ),
                  ),
                if (_studentOnly)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person),
                    title: Text('To ${_student!.name}'),
                    subtitle: Text(_student!.subtitle),
                  )
                else ...[
                  const Text('Who is it for?',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SegmentedButton<_Who>(
                    segments: [
                      const ButtonSegment(
                          value: _Who.classOf, label: Text('Class')),
                      const ButtonSegment(
                          value: _Who.setOf, label: Text('Set')),
                      // One student is for the Registrar and the Bursar; the
                      // Worker sends custom staff no names and refuses it.
                      if (_targets!.canPickStudent)
                        const ButtonSegment(
                            value: _Who.student, label: Text('Student')),
                    ],
                    selected: {_who},
                    onSelectionChanged: _busy
                        ? null
                        : (s) => setState(() => _who = s.first),
                  ),
                  const SizedBox(height: 8),
                  ..._chooser(),
                ],
                const Divider(height: 32),
                TextField(
                  controller: _title,
                  maxLength: 100,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Type it')),
                    ButtonSegment(value: true, label: Text('Upload a file')),
                  ],
                  selected: {_withFile},
                  onSelectionChanged: _busy
                      ? null
                      : (s) => setState(() => _withFile = s.first),
                ),
                const SizedBox(height: 8),
                if (_withFile) ...[
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickFile,
                    icon: const AppIcon(AppIcons.paperclip),
                    label: Text(_file?.name ?? 'Choose a picture or document'),
                  ),
                  TextField(
                    controller: _body,
                    maxLength: 1000,
                    maxLines: 3,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Note with the file (optional)',
                    ),
                  ),
                ] else
                  TextField(
                    controller: _body,
                    maxLength: 1000,
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: 'Message'),
                  ),
                const SizedBox(height: 8),
                // For a placement, a match or an event: the date it is on.
                Row(
                  children: [
                    Expanded(
                      child: Text(_date == null
                          ? 'No date (optional)'
                          : 'Date: ${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _pickDate,
                      child: const Text('Add a date'),
                    ),
                    if (_date != null)
                      IconButton(
                        tooltip: 'Clear the date',
                        icon: const Icon(Icons.clear),
                        onPressed:
                            _busy ? null : () => setState(() => _date = null),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _ready ? _send : null,
                  child: Text(_busy ? 'Sending...' : 'Send'),
                ),
              ],
            ),
    );
  }
}
