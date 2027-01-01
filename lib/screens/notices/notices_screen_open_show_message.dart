part of 'notices_screen.dart';

extension _NoticesScreenStateOpenShowMessage on _NoticesScreenState {
  Future<void> _showMessage(Notice notice) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(notice.title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${notice.kindLabel} · ${_when(notice.createdAt)}'
                  '${notice.fromName.isEmpty ? '' : ' · ${notice.fromName}'}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                Text(notice.body),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );

  String _when(DateTime time) => DateFormat('d MMM yyyy, HH:mm').format(time);
}
