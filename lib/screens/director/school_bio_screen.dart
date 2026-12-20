import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/school_bio.dart';
import '../../data/repositories/school_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import '../../widgets/forms/app_text_field.dart';
import 'image_field.dart';
import '../../data/models/staff_account.dart';

part 'school_bio_screen_load.dart';
part 'school_bio_screen_form.dart';

/// School name, contacts and accreditation codes. The Leading Director edits;
/// other Directors read.
class SchoolBioScreen extends StatefulWidget {
  const SchoolBioScreen({super.key});

  @override
  State<SchoolBioScreen> createState() => _SchoolBioScreenState();
}

class _SchoolBioScreenState extends State<SchoolBioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = SchoolRepository();
  final _name = TextEditingController();
  final _motto = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _year = TextEditingController();
  final _codes = {
    for (final key in schoolCodeLabels.keys) key: TextEditingController(),
  };
  final _verified = <String, bool>{};

  Uint8List? _logo;
  bool _removed = false;
  bool _loading = true;
  bool _loaded = false;
  bool _saving = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _motto,
      _address,
      _phone,
      _email,
      _year,
      ..._codes.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canEdit =
        context.watch<AuthProvider>().staffAccount?.isLeadingDirector ?? false;
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('School profile'),
      ),
      drawer: directorDrawer(context, current: 'school'),
      body: _loading
          ? const AppLoadingIndicator()
          // Never offer to save over details that could not be read.
          : !_loaded
              ? Center(
                  child: TextButton(
                    onPressed: _load,
                    child: Text('${_error?.message ?? ''}\nTap to try again.'),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!canEdit)
                          const Text(
                            'Only the Leading Director can change these.',
                          ),
                        ImageField(
                          label: 'logo',
                          bytes: _logo,
                          onPicked: canEdit
                              ? (b) => setState(() {
                          _logo = b;
                          _removed = false;
                        })
                              : null,
                        ),
                        const SizedBox(height: 16),
                        AbsorbPointer(
                          absorbing: !canEdit,
                          child: _form(),
                        ),
                        if (_error != null) AppInlineError(failure: _error!),
                        if (canEdit)
                          ElevatedButton(
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Saving...' : 'Save'),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
