// ignore_for_file: invalid_use_of_protected_member
part of 'staff_notice_screen.dart';

extension _StaffNoticeScreenStateLoad on _StaffNoticeScreenState {
  Future<void> _load() async {
    try {
      final found = await _api.noticeTargets();
      if (!mounted) return;
      setState(() {
        _targets = found;
        final id = widget.presetStudentId;
        if (id != null) {
          _who = _Who.student;
          _student = found.students?.where((t) => t.id == id).firstOrNull;
          if (_student == null) {
            _loadError = const StudentAccountFailure(
              'That student is not studying now, so a notice cannot be sent.',
              404,
            );
          }
        }
      });
    } on AppFailure catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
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

  bool get _studentOnly => widget.presetStudentId != null;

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
}
