import 'package:material_ui/material_ui.dart';

import '../../../../widgets/staff/section_drawers.dart';
import '../../../common/class_list_screen.dart';
import 'bulk_students_screen.dart';

/// Placing many students at one hospital: start from a class or set, or from a
/// tuition status, mark the students and send them. Each student placed gets
/// a notice; the placement is also on their own placements, where the
/// Registrar can still change it for one student.
class BulkPlacementsScreen extends StatelessWidget {
  const BulkPlacementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Place students')),
      drawer: appDrawer(context, current: 'place-students'),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: const Text('By class or set'),
            subtitle: const Text(
              'Pick a class, mark its students and send them to a hospital.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ClassListScreen(
                  title: 'Place students',
                  onOpen: (context, group) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BulkStudentsScreen(group: group),
                    ),
                  ),
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.price_check),
            title: const Text('By tuition status'),
            subtitle: const Text(
              'Everyone who has cleared tuition, has a balance or has not paid, from any class.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BulkStudentsScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
