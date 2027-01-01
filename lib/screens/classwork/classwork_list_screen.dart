import 'package:material_ui/material_ui.dart';

import '../../data/services/student_account_api.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'classwork_text.dart';

/// Classwork as a student sees it, or what has been shared with everyone.
class ClassworkListScreen extends StatefulWidget {
  final bool public;
  const ClassworkListScreen({super.key, this.public = false});

  @override
  State<ClassworkListScreen> createState() => _ClassworkListScreenState();
}

class _ClassworkListScreenState extends State<ClassworkListScreen> {
  final _api = StudentAccountApi();
  late final _items =
      widget.public ? _api.publicClasswork() : _api.myClasswork();

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  String _detail(Map<String, dynamic> item) {
    final performance = performanceText(item['performance']);
    return [
      '${item['subjectName']}',
      if (widget.public) 'Year ${item['year']} Semester ${item['semester']}',
      if (!widget.public)
        item['published'] != true
            ? 'Marks not out yet'
            : item['mark'] == null
                ? 'No mark for you'
                : 'Your mark ${item['mark']}/${item['outOf']}',
      if (performance != null) 'Class: $performance',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Classwork')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _items,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load the classwork.'));
          }
          final items = snap.data;
          if (items == null) return const AppLoadingIndicator();
          if (items.isEmpty) {
            return const Center(child: Text('Nothing here yet.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final item in items)
                Card(
                  child: ListTile(
                    title: Text(item['title'] as String),
                    subtitle: Text(_detail(item)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
