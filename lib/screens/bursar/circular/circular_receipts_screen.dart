import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/models/circular.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_receipt.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import 'circular_action.dart';
import 'receipt_dialog.dart';
import 'receipt_rows.dart';

part 'circular_receipts_parts.dart';

/// The requirements each student has brought for the circular of
/// [semester], so the Bursar can tick them off as they arrive.
class CircularReceiptsScreen extends StatefulWidget {
  final String semester;

  const CircularReceiptsScreen({super.key, required this.semester});

  @override
  State<CircularReceiptsScreen> createState() => _CircularReceiptsScreenState();
}

class _CircularReceiptsScreenState extends State<CircularReceiptsScreen> {
  final _repository = CircularRepository();
  late final _fees = FeeRepository().watchAllCurrent();
  late final _classes = _repository.watchClasses(widget.semester);
  late final _receipts = _repository.watchReceipts(widget.semester);
  late final _circular = _repository.watchCircular(widget.semester);
  String _query = '';
  ReceiptFilter _filter = ReceiptFilter.all;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StudentFee>>(
      stream: _fees,
      builder: (context, fees) => StreamBuilder<List<CircularClass>>(
        stream: _classes,
        builder: (context, classes) =>
            StreamBuilder<Map<String, CircularReceipt>>(
          stream: _receipts,
          builder: (context, saved) => StreamBuilder<Circular?>(
            stream: _circular,
            builder: (context, circular) {
              final ready = fees.hasData &&
                  classes.hasData &&
                  saved.hasData &&
                  circular.hasData;
              final failed =
                  fees.hasError || classes.hasError || saved.hasError;
              return Scaffold(
                appBar: AppBar(title: const Text('Requirements received')),
                body: failed
                    ? const Center(child: Text('Could not load the students.'))
                    : !ready
                        ? const Center(child: CircularProgressIndicator())
                        : _content(
                            context,
                            receiptRows(fees.data!, classes.data!, saved.data!),
                            circular.data?.isDraft ?? true,
                          ),
              );
            },
          ),
        ),
      ),
    );
  }
}
