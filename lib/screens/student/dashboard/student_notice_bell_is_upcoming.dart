// ignore_for_file: invalid_use_of_protected_member
part of 'student_notice_bell.dart';

extension _StudentNoticeBellStateIsUpcoming on _StudentNoticeBellState {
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
}
