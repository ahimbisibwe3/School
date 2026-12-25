import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/utils/save_file.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/student_record.dart';
import '../../../data/services/student_account_api.dart';
import '../../../data/services/student_topics.dart';

/// The student's notice bell, with a count of unseen notices.
class StudentNoticeBell extends StatefulWidget {
  final StudentRecord student;
  const StudentNoticeBell({super.key, required this.student});

  @override
  State<StudentNoticeBell> createState() => _StudentNoticeBellState();
}

class _StudentNoticeBellState extends State<StudentNoticeBell>
    with WidgetsBindingObserver {
  final _api = StudentAccountApi();
  List<Map<String, dynamic>> _notices = const [];
  Set<String> _seen = {};

  /// A notice about a date that has not passed yet.
  bool _isUpcoming(Map<String, dynamic> n) {
    final date = DateTime.tryParse('${n['eventDate'] ?? ''}');
    final now = DateTime.now();
    return date != null && !date.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// Coming up first (soonest first), then the rest, newest first.
  List<Map<String, dynamic>> get _ordered {
    final upcoming = _notices.where(_isUpcoming).toList()
      ..sort((a, b) => '${a['eventDate']}'.compareTo('${b['eventDate']}'));
    return [...upcoming, ..._notices.where((n) => !_isUpcoming(n))];
  }

  String get _seenKey => 'seen_notices_${widget.student.admissionNumber}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final p = widget.student.programType.name;
    final y = widget.student.year;
    final set = widget.student.setNumber;
    unawaited(StudentTopics.follow([
      'all',
      'p_$p',
      'y_$y',
      'p_${p}_y_$y',
      // A notice to one set or to this student alone; the Worker's key for a
      // set writes the point of x.5 as a dash.
      if (set != null)
        'p_${p}_set_${(set == set.truncate() ? '${set.truncate()}' : '$set').replaceFirst('.', '-')}',
      's_${widget.student.id}',
    ]));
    unawaited(_load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final found = await _api.studentNotices();
      if (!mounted) return;
      setState(() {
        _notices = found;
        _seen = (prefs.getStringList(_seenKey) ?? const <String>[]).toSet();
      });
    } catch (_) {
      // Offline: keep what is shown.
    }
  }

  Future<void> _openFile(Map<String, dynamic> notice) async {
    final name = '${notice['fileName']}';
    try {
      final bytes = await _api.noticeFile('${notice['id']}');
      if (!mounted) return;
      await openToPrint(context, name, bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the file.')),
      );
    }
  }

  Future<void> _open() async {
    await _load();
    if (!mounted) return;
    final ids = [for (final n in _notices) '${n['id']}'];
    setState(() => _seen = ids.toSet());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_seenKey, ids);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Notices')),
          body: _notices.isEmpty
              ? const Center(child: Text('No notices'))
              : ListView(
                  children: [
                    for (final n in _ordered)
                      ListTile(
                        leading: _isUpcoming(n) ? const AppIcon(AppIcons.spiralCalendar) : null,
                        title: Text('${n['title']}'),
                        subtitle: Text(
                            '${n['eventDate'] == null ? '' : 'Date: ${n['eventDate']}\n'}'
                            '${n['body']}\n${n['fromName']}'),
                        trailing: n['fileName'] == null
                            ? null
                            : IconButton(
                                tooltip: 'Open ${n['fileName']}',
                                icon: const AppIcon(AppIcons.paperclip),
                                onPressed: () => _openFile(n),
                              ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = _notices.where((n) => !_seen.contains('${n['id']}')).length;
    return IconButton(
      tooltip: 'Notices',
      onPressed: _open,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const AppIcon(AppIcons.bell),
      ),
    );
  }
}
