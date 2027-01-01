import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/drug_stock_item.dart';
import '../../../data/repositories/drug_stock_repository.dart';
import '../../../data/services/notification_api.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/staff/section_drawers.dart';

part 'drug_stock_screen_dialogs.dart';
part 'drug_stock_screen_lists.dart';
part 'drug_stock_screen_item_dialog.dart';
part 'drug_stock_screen_adjust_dialog.dart';
part 'drug_stock_screen_item_dialog_actions.dart';
part 'drug_stock_screen_lists_more.dart';

/// The school's drug stock. The Nurse adds drugs and takes stock out or adds
/// it; the Principal, Deputy, Registrar and Bursar only read. Every change
/// goes through the Worker, which logs it and tells the office when a drug
/// runs out or runs low.
class DrugStockScreen extends StatefulWidget {
  const DrugStockScreen({super.key});

  @override
  State<DrugStockScreen> createState() => _DrugStockScreenState();
}

class _DrugStockScreenState extends State<DrugStockScreen> {
  final _repository = DrugStockRepository();
  final _api = NotificationApi();
  late final Stream<List<DrugStockItem>> _items = _repository.watchItems();
  late final Stream<List<DrugStockLogEntry>> _log = _repository.watchLog();

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  void _tell(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs a change and reports what happened, whatever went wrong.
  Future<void> _run(Future<String?> Function() change, String done) async {
    try {
      final alert = await change();
      _tell(switch (alert) {
        'out' => '$done The Principal, Deputy and Bursar were told it is out '
            'of stock.',
        'low' => '$done The Principal, Deputy and Bursar were told it is '
            'running low.',
        _ => done,
      });
    } on AppFailure catch (e) {
      _tell(e.message);
    } catch (_) {
      _tell('Something went wrong. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canChange = StaffAccess.of(context).isNurse;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Drug stock'),
          bottom: const TabBar(tabs: [Tab(text: 'Stock'), Tab(text: 'History')]),
        ),
        drawer: appDrawer(context, current: 'stock'),
        floatingActionButton: canChange
            ? FloatingActionButton.extended(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: const Text('Add a drug'),
              )
            : null,
        body: TabBarView(
          children: [
            _stockTab(canChange),
            _historyTab(),
          ],
        ),
      ),
    );
  }
}
