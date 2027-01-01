// ignore_for_file: invalid_use_of_protected_member
part of 'uhpab_publish_screen.dart';

extension _UhpabPublishScreenStateCanPublish on _UhpabPublishScreenState {
  bool get _canPublish =>
      _verified && _typed.text.trim() == kPublishWord && !_alreadyRecorded;

  Future<void> _load() async {
    final key = _semesterKey;
    if (key == null) return;
    setState(() {
      _stage = _Stage.loading;
      _error = null;
    });
    try {
      final recorded = await _repository.isRecorded(key);
      final plan = await _repository.buildPlan(key);
      final registered = {for (final o in plan.outcomes) o.student.id};
      final students = await StudentRepository().watchAllStudents().first;
      final unregistered = [
        for (final s in students)
          if (s.isEnrolled && !registered.contains(s.id))
            '${s.name} · ${s.admissionNumber}',
      ]..sort();
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _unregistered = unregistered;
        _alreadyRecorded = recorded;
        _verified = false;
        _typed.clear();
        _stage = _Stage.summary;
      });
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _stage = _Stage.pick;
        });
      }
    }
  }

  Future<void> _publish() async {
    final key = _semesterKey;
    final plan = _plan;
    if (key == null || plan == null || !_canPublish) return;
    setState(() {
      _stage = _Stage.publishing;
      _done = 0;
      _total = plan.work.length;
      _error = null;
    });
    try {
      await _repository.publish(
        semesterKey: key,
        plan: plan,
        onProgress: (done, total) {
          if (mounted) {
            setState(() {
              _done = done;
              _total = total;
            });
          }
        },
      );
      if (mounted) setState(() => _stage = _Stage.done);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _stage = _Stage.confirm;
        });
      }
    }
  }
}
