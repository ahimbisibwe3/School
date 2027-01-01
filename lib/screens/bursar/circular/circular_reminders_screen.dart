import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/carried_balance.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_class_for.dart';
import '../../../data/models/circular_receipt.dart';
import '../../../data/models/circular_reminder.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import 'circular_action.dart';

part 'circular_reminders_parts.dart';

/// Mid-semester reminders: who still owes tuition or requirements, worked
/// out from the fee records and what each student has brought. Each reminder
/// is a record of that day and cannot be changed; the next one is a new one.
class CircularRemindersScreen extends StatefulWidget {
  final String semester;

  const CircularRemindersScreen({super.key, required this.semester});

  @override
  State<CircularRemindersScreen> createState() =>
      _CircularRemindersScreenState();
}

class _CircularRemindersScreenState extends State<CircularRemindersScreen> {
  final _repository = CircularRepository();
  final _note = TextEditingController();
  final _subs = <StreamSubscription<Object?>>[];
  List<StudentFee>? _fees;
  List<CircularClass>? _classes;
  Map<String, CircularReceipt> _receipts = const {};
  Map<String, CarriedBalance> _balances = const {};
  Map<String, List<CircularReminder>> _sent = const {};
  String _query = '';
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    void on<T>(Stream<T> s, void Function(T) set) => _subs.add(
          s.listen(
            (v) => setState(() => set(v)),
            onError: (_) => setState(() => _failed = true),
          ),
        );
    on(FeeRepository().watchAllCurrent(), (v) => _fees = v);
    on(_repository.watchClasses(widget.semester), (v) => _classes = v);
    on(_repository.watchReceipts(widget.semester), (v) => _receipts = v);
    on(_repository.watchBalances(widget.semester), (v) => _balances = v);
    on(_repository.watchReminders(widget.semester), (v) => _sent = v);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _fees != null && _classes != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment reminders')),
      body: _failed
          ? const Center(child: Text('Could not load the reminders.'))
          : !ready
              ? const Center(child: CircularProgressIndicator())
              : _content(context, _pending()),
    );
  }
}
