import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/fee_view.dart';
import '../../bursar/fee_status_label.dart';
import '../../../data/models/student_fee.dart';
import 'fee_card_slips.dart';

class FeeCard extends StatelessWidget {
  final FeeView view;
  const FeeCard(this.view, {super.key});

  @override
  Widget build(BuildContext context) {
    final fee = view.fee;
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Year ${fee.year} · Semester ${fee.semester}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(fee.name),
            Text(fee.admissionNumber.isEmpty ? 'No admission number yet' : fee.admissionNumber),
            Text('Payment code: ${fee.paymentNumber}'),
            Text(kTrackDefinitions[fee.programType]?.label ??
                fee.programType.name),
            const SizedBox(height: 8),
            Text('Tuition: ${formatUgx(fee.tuition)}'),
            if (fee.broughtForward > 0)
              Text('Brought forward: ${formatUgx(fee.broughtForward)}'),
            Text('Paid: ${formatUgx(fee.paid)}'),
            Text(
              '${fee.balance < 0 ? 'Credit' : 'Balance'}: '
              '${formatUgx(fee.balance.abs())}',
            ),
            const SizedBox(height: 8),
            FeeStatusLabel(fee.status),
            const SizedBox(height: 8),
            FeeSlipButtons(view),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Payments'),
              children: [
                if (view.payments.isEmpty) const Text('No payments recorded.'),
                for (final p in view.payments)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatUgx(p.amount)),
                    subtitle: Text(
                      '${p.method.label} · ${p.reference}'
                      '${p.when == null ? '' : '\n${DateFormat('d MMM yyyy, HH:mm').format(p.when!)}'}',
                    ),
                    trailing: p.method == PaymentMethod.correction
                        ? null
                        : ReceiptButton(view, p),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
