import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'letters_to_confirm_screen.dart';
import 'pay_to_screen.dart';
import 'payment_dialogs.dart';
import '../../../widgets/common/action_stack.dart';

part 'application_payments_screen_reload.dart';

const _filters = [
  ('awaiting', 'To check'),
  ('unpaid', 'Not paid'),
  ('rejected', 'Rejected'),
  ('confirmed', 'Confirmed'),
];

/// Application fees. The Bursar confirms what reached the school; assistants
/// see the list only (the Worker enforces both).
class ApplicationPaymentsScreen extends StatefulWidget {
  const ApplicationPaymentsScreen({super.key});

  @override
  State<ApplicationPaymentsScreen> createState() =>
      _ApplicationPaymentsScreenState();
}

class _ApplicationPaymentsScreenState extends State<ApplicationPaymentsScreen> {
  final _api = AdmissionApi();
  late Future<List<AdmissionRecord>> _records = _api.payments();
  String _filter = 'awaiting';
  String _query = '';
  bool _busy = false;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isBursar =
        context.watch<AuthProvider>().resolvedRole == UserRole.bursar;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application fees'),
        actions: [
          IconButton(
            icon: const Icon(Icons.mail_outline),
            tooltip: 'Admission letters',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LettersToConfirmScreen(canConfirm: isBursar),
              ),
            ),
          ),
          if (isBursar)
            IconButton(
              icon: const AppIcon(AppIcons.mobilePhone),
              tooltip: 'Numbers to pay to',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PayToScreen()),
              ),
            ),
        ],
      ),
      body: FutureBuilder<List<AdmissionRecord>>(
        future: _records,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppLoadingIndicator();
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return AppErrorDisplay(
              failure: error is AppFailure
                  ? error
                  : UnknownFailure(error.toString()),
              onRetry: _reload,
            );
          }
          final all = snapshot.data!;
          final shown = [
            for (final r in all)
              if (r.paymentStatus == _filter && r.matches(_query)) r,
          ];
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
                    labelText: 'Name, reference or transaction ID',
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (status, label) in _filters)
                      ChoiceChip(
                        label: Text(
                          '$label (${all.where((r) => r.paymentStatus == status).length})',
                        ),
                        selected: _filter == status,
                        onSelected: (_) => setState(() => _filter = status),
                      ),
                  ],
                ),
                if (shown.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Nothing here.', textAlign: TextAlign.center),
                  ),
                for (final record in shown) _card(record, isBursar),
              ],
            ),
          );
        },
      ),
    );
  }
}
