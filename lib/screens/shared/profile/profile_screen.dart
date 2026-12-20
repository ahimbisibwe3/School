import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/repositories/profile_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/forms/app_text_field.dart';
import '../../../widgets/profile/photo_field.dart';

part 'profile_screen_load.dart';

/// A staff member's or tutor's own photo and phone.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _repository = ProfileRepository();

  Uint8List? _photo;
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
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name =
        auth.staffAccount?.name ?? auth.tutorAccount?.name ?? 'Signed in';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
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
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      PhotoField(
                        name: name,
                        bytes: _photo,
                        onChanged: (b) => setState(() {
                          _photo = b;
                          _removed = b == null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _phone,
                        label: 'Phone',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v ?? '').trim().length > 60
                            ? 'At most 60 characters'
                            : null,
                      ),
                      if (_error != null) AppInlineError(failure: _error!),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'Saving...' : 'Save'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
