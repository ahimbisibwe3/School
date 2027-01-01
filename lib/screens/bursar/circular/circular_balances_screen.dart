import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/balance_suggestion.dart';
import '../../../data/models/carried_balance.dart';
import '../../../data/models/circular.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/circular_earlier.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import 'balance_dialog.dart';
import 'balance_rows.dart';
import 'circular_action.dart';

part 'circular_balances_actions.dart';
part 'circular_balances_parts.dart';

/// What each student still owes from before, shown on the circular of
/// [semester]. Editable while that circular is a draft.
class CircularBalancesScreen extends StatefulWidget {
  final String semester;

  const CircularBalancesScreen({super.key, required this.semester});

  @override
  State<CircularBalancesScreen> createState() => _CircularBalancesScreenState();
}

class _CircularBalancesScreenState extends State<CircularBalancesScreen> {
  final _repository = CircularRepository();
  late final _fees = FeeRepository().watchAllCurrent();
  late final _balances = _repository.watchBalances(widget.semester);
  late final _circular = _repository.watchCircular(widget.semester);

  /// Earlier circulars and receipts, for the suggestions. If they cannot be
  /// read the suggestions simply have less to go on.
  late final Future<Map<String, List<EarlierCircular>>> _earlier =
      loadEarlierCirculars(_repository, widget.semester).catchError(
        (_) => <String, List<EarlierCircular>>{},
      );
  String _query = '';
  BalanceFilter _filter = BalanceFilter.all;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StudentFee>>(
      stream: _fees,
      builder: (context, fees) => StreamBuilder<Map<String, CarriedBalance>>(
        stream: _balances,
        builder: (context, saved) => StreamBuilder<Circular?>(
          stream: _circular,
          builder: (context, circular) => FutureBuilder<
              Map<String, List<EarlierCircular>>>(
            future: _earlier,
            builder: (context, earlier) {
            final ready = fees.hasData &&
                saved.hasData &&
                circular.hasData &&
                earlier.hasData;
            return Scaffold(
              appBar: AppBar(title: const Text('Balances from before')),
              body: fees.hasError || saved.hasError
                  ? const Center(child: Text('Could not load the students.'))
                  : !ready
                  ? const Center(child: CircularProgressIndicator())
                  : _content(
                      context,
                      balanceRows(
                        fees.data!,
                        saved.data!,
                        semester: widget.semester,
                        earlier: earlier.data!,
                      ),
                      circular.data!.isDraft,
                    ),
            );
            },
          ),
        ),
      ),
    );
  }
}
