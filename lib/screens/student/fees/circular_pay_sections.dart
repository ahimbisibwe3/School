import 'package:material_ui/material_ui.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/circular_payment.dart';
import '../../../data/models/circular_view_extras.dart';
import 'circular_sections.dart';

class CircularBalanceSection extends StatelessWidget {
  final CircularBalanceView balance;

  const CircularBalanceSection(this.balance, {super.key});

  @override
  Widget build(BuildContext context) =>
      CircularSection(title: 'Balance from before', children: [
        if (balance.isClear)
          const Text('Nothing is behind from earlier semesters.')
        else ...[
          if (!balance.tuitionClear)
            Text('Fees behind: ${formatUgx(balance.tuitionBehind)}'),
          for (final item in balance.requirementsBehind)
            Text('• Still to bring: ${item.name} (${item.quantity})'),
        ],
      ]);
}

class CircularPaySection extends StatelessWidget {
  final CircularPayment payment;

  const CircularPaySection(this.payment, {super.key});

  @override
  Widget build(BuildContext context) =>
      CircularSection(title: 'How to pay', children: [
        if (payment.noCash)
          const Text(
            'Cash is not accepted at the Bursar\'s office.',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        if (payment.schoolPay)
          const Text('Pay through your student School Pay code.'),
        if (payment.bankName.isNotEmpty)
          Text('Or pay into ${payment.bankName}, account '
              '${payment.accountNumber}, in the name of '
              '${payment.accountName}.'),
      ]);
}

class CircularReportingSection extends StatelessWidget {
  final CircularReporting reporting;

  const CircularReportingSection(this.reporting, {super.key});

  @override
  Widget build(BuildContext context) =>
      CircularSection(title: 'Reporting', children: [
        Text('Report on ${circularDay(reporting.date)}'
            '${reporting.time.isEmpty ? '' : ' before ${reporting.time}'}.'),
        if (reporting.note.isNotEmpty) Text(reporting.note),
      ]);
}
