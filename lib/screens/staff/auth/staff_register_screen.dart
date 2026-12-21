import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/phone_number.dart';
import '../../../core/constants/position_suggestions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/staff_application.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/auth_scaffold.dart';
import '../../../widgets/forms/app_text_field.dart';
import 'position_picker.dart';

part 'staff_register_screen_is_tutor.dart';
part 'staff_register_screen_form_children.dart';
part 'staff_register_screen_submit_children.dart';

/// Staff apply for themselves. Nothing is granted: the Principal or Deputy
/// approves, then assigns any roles.
class StaffRegisterScreen extends StatefulWidget {
  const StaffRegisterScreen({super.key});

  @override
  State<StaffRegisterScreen> createState() => _StaffRegisterScreenState();
}

class _StaffRegisterScreenState extends State<StaffRegisterScreen> {
  static const _other = 'Other';

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _title = TextEditingController();
  final _description = TextEditingController();

  final List<String> _positions = _listed(suggestedPositions);
  String? _selected;
  bool _submitting = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    // Continuing after Google: the name Google has is a good start.
    final auth = context.read<AuthProvider>();
    if (auth.needsRegistration) {
      _name.text = auth.firebaseUser?.displayName?.trim() ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name, _email, _phone, _password, _confirm, _title, _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The suggestions and Tutor, without repeats,
  /// in alphabetical order. Senior titles are never listed.
  static List<String> _listed(
    Iterable<String> suggestions,
  ) {
    final all = <String, String>{
      for (final t in [...suggestions, tutorPosition])
        if (!StaffApplication.isSeniorTitle(t)) t.toLowerCase(): t,
    };
    return all.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  bool get _isOther => _selected == _other;

  @override
  Widget build(BuildContext context) {
    final google = context.watch<AuthProvider>().needsRegistration;
    final googleEmail = context.read<AuthProvider>().firebaseUser?.email ?? '';
    // Step 1: pick the position. Step 2: the form for it.
    if (_selected == null) {
      return AuthScaffold(
        title: 'Create account',
        child: PositionPicker(
          positions: _positions,
          otherLabel: _other,
          onSelected: (p) => setState(() => _selected = p),
        ),
      );
    }

    return AuthScaffold(
      title: 'Create account',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ..._headerChildren(),
            ..._identityChildren(google, googleEmail),
            ..._otherChildren(),
            ..._passwordChildren(context, google),
            ..._submitChildren(google),
          ],
        ),
      ),
    );
  }
}
