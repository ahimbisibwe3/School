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

/// A custom-position staff member (chaplain, askari, matron...) sends a
/// notice to a class, a set or one student. It is typed or a file. They see
/// student names and class/set only.
class StaffNoticeScreen extends StatefulWidget {
  /// Opened from a student's Documents tab: that student is chosen first.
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

  List<NoticeTarget>? _targets;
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

  Future<void> _load() async {
    try {
      final found = await _api.noticeTargets();
      if (!mounted) return;
      setState(() {
        _targets = found;
        final id = widget.presetStudentId;
        if (id != null) {
          _student = found.where((t) => t.id == id).firstOrNull;
          if (_student != null) _who = _Who.student;
        }
      });
    } on AppFailure catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  List<({ProgramType programme, int year})> get _classes {
    final seen = <String, ({ProgramType programme, int year})>{};
    for (final t in _targets ?? const <NoticeTarget>[]) {
      seen['${t.programme.name}_${t.year}'] =
          (programme: t.programme, year: t.year);
    }
    final list = seen.values.toList()
      ..sort((a, b) => a.programme.index != b.programme.index
          ? a.programme.index.compareTo(b.programme.index)
          : a.year.compareTo(b.year));
    return list;
  }

  List<({ProgramType programme, num set})> get _sets {
    final seen = <String, ({ProgramType programme, num set})>{};
    for (final t in _targets ?? const <NoticeTarget>[]) {
      final s = t.setNumber;
      if (s != null) seen['${t.programme.name}_$s'] = (programme: t.programme, set: s);
    }
    final list = seen.values.toList()
      ..sort((a, b) => a.programme.index != b.programme.index
          ? a.programme.index.compareTo(b.programme.index)
          : a.set.compareTo(b.set));
    return list;
  }

  NoticeScope? get _scope {
    switch (_who) {
      case _Who.classOf:
        final c = _class;
        return c == null ? null : NoticeScope.classOf(c.programme, c.year);
      case _Who.setOf:
        final s = _set;
        return s == null ? null : NoticeScope.setOf(s.programme, s.set);
      case _Who.student:
        final s = _student;
        return s == null ? null : NoticeScope.student(s.id);
    }
  }

  bool get _ready =>
      !_busy &&
      _scope != null &&
      _title.text.trim().isNotEmpty &&
      (_withFile ? _file != null : _body.text.trim().isNotEmpty);

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: UploadRules.allowedExtensions,
    );
    final picked = result?.files.firstOrNull;
    if (picked == null || !mounted) return;
    if (picked.path == null ||
        picked.size == 0 ||
        !UploadRules.isWithinSizeLimit(picked.size)) {
      _say('${picked.name} is empty or larger than '
          '${UploadRules.maxFileSizeLabel}.');
      return;
    }
    setState(() => _file = picked);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _send() async {
    final scope = _scope;
    if (scope == null) return;
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      final file = _withFile ? _file : null;
      if (file != null) {
        await _api.uploadNoticeFile(
          requestId: _requestId,
          fileName: file.name,
          bytes: await File(file.path!).readAsBytes(),
        );
      }
      await _api.sendStaffNotice(
        requestId: _requestId,
        title: _title.text.trim(),
        body: _body.text.trim(),
        scope: scope,
        fileName: file?.name,
        eventDate: _date == null
            ? null
            : '${_date!.year}-${_date!.month.toString().padLeft(2, '0')}-${_date!.day.toString().padLeft(2, '0')}',
      );
      _say('Notice sent.');
      if (mounted) navigator.pop();
    } on AppFailure catch (e) {
      _say(e.message);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notice to students')),
      body: _targets == null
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
                const Text('Who is it for?',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<_Who>(
                  segments: const [
                    ButtonSegment(value: _Who.classOf, label: Text('Class')),
                    ButtonSegment(value: _Who.setOf, label: Text('Set')),
                    ButtonSegment(value: _Who.student, label: Text('Student')),
                  ],
                  selected: {_who},
                  onSelectionChanged: _busy
                      ? null
                      : (s) => setState(() => _who = s.first),
                ),
                const SizedBox(height: 8),
                ..._chooser(),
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

  Widget _choice({
    required bool chosen,
    required VoidCallback onTap,
    required String title,
    String? subtitle,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        selected: chosen,
        onTap: _busy ? null : onTap,
        leading: Icon(
          chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
      );

  List<Widget> _chooser() {
    switch (_who) {
      case _Who.classOf:
        final classes = _classes;
        if (classes.isEmpty) return [const Text('No classes yet.')];
        return [
          for (final c in classes)
            _choice(
              chosen: _class?.programme == c.programme && _class?.year == c.year,
              onTap: () => setState(() => _class = c),
              title: '${NoticeTarget.programmeLabel(c.programme)}, '
                  'year ${c.year}',
            ),
        ];
      case _Who.setOf:
        final sets = _sets;
        if (sets.isEmpty) return [const Text('No sets have been set yet.')];
        return [
          for (final s in sets)
            _choice(
              chosen: _set?.programme == s.programme && _set?.set == s.set,
              onTap: () => setState(() => _set = s),
              title: '${NoticeTarget.programmeLabel(s.programme)}, '
                  'set ${NoticeTarget.setLabel(s.set)}',
            ),
        ];
      case _Who.student:
        final query = _search.text.trim().toLowerCase();
        final matches = [
          for (final t in _targets!)
            if (query.isEmpty || t.name.toLowerCase().contains(query)) t,
        ].take(30).toList();
        return [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search a name',
              prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
            ),
          ),
          for (final t in matches)
            _choice(
              chosen: _student?.id == t.id,
              onTap: () => setState(() => _student = t),
              title: t.name,
              subtitle: t.subtitle,
            ),
          if (matches.isEmpty) const Text('No student with that name.'),
        ];
    }
  }
}
