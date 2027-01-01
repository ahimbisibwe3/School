import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/result_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/forms/app_text_field.dart';
import '../../../widgets/profile/pick_photo.dart';
import 'admission_draft_store.dart';
import 'admission_form_data.dart';

part 'apply_later_steps.dart';
part 'apply_send.dart';
part 'apply_steps.dart';
part 'apply_later_steps_pick_proof.dart';
part 'apply_later_steps_payment_step.dart';
part 'apply_send_done.dart';
part 'apply_steps_pick_birth_date.dart';
part 'apply_screen_flow.dart';
part 'apply_screen_views.dart';
part 'apply_later_steps_more.dart';

/// Where the last reference number is kept on this device.
const admissionReferenceKey = 'admission_reference';

const _stepNames = ['Programmes', 'Personal', 'Grades and files', 'Payment'];

/// Applying for admission, in four steps. Open without sign-in.
class ApplyScreen extends StatefulWidget {
  const ApplyScreen({super.key});

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen>
    with WidgetsBindingObserver {
  final _api = AdmissionApi();
  final _form = AdmissionFormData();
  final _scroll = ScrollController();

  List<AdmissionIntake>? _intakes;
  PaymentDetails? _payment;
  AppFailure? _loadError;
  AppFailure? _error;
  int _step = 0;
  bool _sending = false;
  String? _reference;

  /// An earlier, unfinished application was taken back on this phone.
  bool _restored = false;
  bool _draftChecked = false;

  AdmissionDraft? _draft;
  String _draftForm = '';
  final Map<PickedDocument, String> _uploaded = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _keepDraft();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keepDraft();
    _api.close();
    _form.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    final started = _intakes?.isNotEmpty == true && _reference == null;
    if (_reference != null) {
      body = _done();
    } else if (_loadError != null) {
      body = AppErrorDisplay(failure: _loadError!, onRetry: _load);
    } else if (_intakes == null) {
      body = const AppLoadingIndicator();
    } else if (_intakes!.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Applications are closed at the moment.'),
        ),
      );
    } else {
      body = _formBody();
    }
    return PopScope(
      canPop: !started,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_sending) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Apply for admission'),
          actions: [
            if (_reference == null)
              TextButton(
                onPressed: () =>
                    context.push(AppRoutes.publicApplicationStatus),
                child: const Text('My status'),
              ),
          ],
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}
