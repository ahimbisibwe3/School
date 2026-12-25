import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/utils/result_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/admission.dart';
import '../../../data/models/admission_copy.dart';
import '../../../data/services/admission_api.dart';
import '../../../data/services/notification_service.dart';
import 'admission_form_data.dart';
import 'applicant_progress.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';
import 'apply_screen.dart' show admissionReferenceKey;

part 'application_status_screen_fill_reference.dart';
part 'application_status_screen_send_payment.dart';
part 'application_status_screen_application_pdf.dart';
part 'application_status_screen_decision.dart';
part 'application_status_screen_result.dart';

/// An applicant looks up their application with its reference and phone
/// number, sends the payment again if it was not accepted, and downloads the
/// receipt once it is confirmed.
class ApplicationStatusScreen extends StatefulWidget {
  const ApplicationStatusScreen({super.key});

  @override
  State<ApplicationStatusScreen> createState() =>
      _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState extends State<ApplicationStatusScreen> {
  final _api = AdmissionApi();
  final _reference = TextEditingController();
  final _phone = TextEditingController();
  final _payer = TextEditingController();
  final _transaction = TextEditingController();

  ApplicationState? _state;
  AppFailure? _error;
  String _method = 'mtn';
  bool _busy = false;
  PickedDocument? _proof;
  bool _notifyOn = false;

  @override
  void initState() {
    super.initState();
    _fillReference();
  }

  @override
  void dispose() {
    _api.close();
    _reference.dispose();
    _phone.dispose();
    _payer.dispose();
    _transaction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Application status')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppTextField(
                controller: _reference,
                label: 'Reference number (CONFIGSCH-...)',
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _phone,
                label: 'Phone number on the application',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _busy ? null : _check,
                child: const Text('Check'),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null) AppInlineError(failure: _error!),
              if (_state != null) ..._result(_state!),
            ],
          ),
        ),
      );
}
