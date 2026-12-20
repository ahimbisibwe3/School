import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/school_bio.dart';
import '../../data/repositories/school_repository.dart';
import '../../data/repositories/staff_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import '../../widgets/staff/director_drawer.dart';
import '../../widgets/staff/staff_drawer.dart';
import '../../widgets/forms/app_text_field.dart';
import '../../data/repositories/profile_repository.dart';
import '../../widgets/profile/photo_field.dart';

part 'director_profile_screen_load.dart';

/// A Director's own name, photo, phone and address.
class DirectorProfileScreen extends StatefulWidget {
  const DirectorProfileScreen({super.key});

  @override
  State<DirectorProfileScreen> createState() => _DirectorProfileScreenState();
}

class _DirectorProfileScreenState extends State<DirectorProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _school = SchoolRepository();
  final _staff = StaffRepository();

  Uint8List? _photo;
  bool _removed = false;
  bool _loading = true;
  bool _loaded = false;
  bool _saving = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _name.text = context.read<AuthProvider>().staffAccount?.name ?? '';
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Profile'),
      ),
      drawer: directorDrawer(context, current: 'profile'),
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
                        name: _name.text,
                        bytes: _photo,
                        onChanged: (b) => setState(() {
                          _photo = b;
                          _removed = b == null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _name,
                        label: 'Full name',
                        validator: (v) => (v ?? '').trim().length < 2
                            ? 'Enter your full name'
                            : _limit(v, 100),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _phone,
                        label: 'Phone',
                        keyboardType: TextInputType.phone,
                        validator: (v) => _limit(v, 60),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        controller: _address,
                        label: 'Address',
                        validator: (v) => _limit(v, 300),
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
