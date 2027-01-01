import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/utils/fee_slip_pdf.dart';
import '../../../core/utils/fee_slips.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/fee_view.dart';
import '../../../data/models/school_bio.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/school_repository.dart';
import '../../../widgets/common/action_stack.dart';

/// Saves a slip as a PDF; the school heading is read when it can be.
Future<void> _saveSlip(
  BuildContext context,
  String fileName,
  List<SlipLine> Function(SchoolBio? bio) build,
) async {
  SchoolBio? bio;
  try {
    bio = await SchoolRepository().fetchBio();
  } catch (_) {
    // The slip still prints, with the school's name.
  }
  if (!context.mounted) return;
  await saveToPhone(context, fileName, slipPdf(build(bio)));
}

String _base(FeeView view) =>
    '${view.fee.paymentNumber}-Y${view.fee.year}S${view.fee.semester}';

/// Statement, receipts, or both, for one semester.
class FeeSlipButtons extends StatelessWidget {
  final FeeView view;
  const FeeSlipButtons(this.view, {super.key});

  @override
  Widget build(BuildContext context) {
    final hasReceipts =
        view.payments.any((p) => p.method != PaymentMethod.correction);
    final now = DateTime.now();
    return ActionStack(
      children: [
        OutlinedButton.icon(
          icon: const AppIcon(AppIcons.pageFacingUp),
          label: const Text('Statement'),
          onPressed: () => _saveSlip(context, 'statement-${_base(view)}.pdf',
              (bio) => statementLines(view, bio, now)),
        ),
        if (hasReceipts)
          OutlinedButton.icon(
            icon: const Icon(Icons.receipt_long),
            label: const Text('Statement and receipts'),
            onPressed: () => _saveSlip(context, 'fees-${_base(view)}.pdf',
                (bio) => everything(view, bio, now)),
          ),
      ],
    );
  }
}

/// The receipt of one payment.
class ReceiptButton extends StatelessWidget {
  final FeeView view;
  final FeePayment payment;
  const ReceiptButton(this.view, this.payment, {super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.download),
        tooltip: 'Download receipt',
        onPressed: () => _saveSlip(
          context,
          'receipt-${_base(view)}-${payment.reference.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')}.pdf',
          (bio) => receiptLines(view, payment, bio, DateTime.now()),
        ),
      );
}
