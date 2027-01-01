part of 'subject_classwork_screen.dart';

extension _SubjectClassworkScreenStateBody on _SubjectClassworkScreenState {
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
