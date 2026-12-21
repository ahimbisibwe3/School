// ignore_for_file: invalid_use_of_protected_member

part of 'admin_students_screen.dart';

extension _StudentRegisterDrawer on _AdminStudentsScreenState {
  Widget _buildRegisterDrawer() {
    return Drawer(
      width: 340,
      child: Builder(
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            // Keeps the lower fields reachable above the keyboard.
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Register a Student (Admission)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _nameController,
                  label: 'Full Name',
                ),
                const SizedBox(height: 12),
                _buildIntakeFields(),
                const SizedBox(height: 12),
                AcademicStructurePicker(
                  initialTrack: _selectedTrack,
                  initialYear: _selectedYear,
                  initialSemester: _selectedSemester,
                  onChanged: (track, year, semester) {
                    setState(() {
                      _selectedTrack = track;
                      _selectedYear = year;
                      _selectedSemester = semester;
                    });
                    _refreshAdmissionDefaults();
                  },
                ),
                const SizedBox(height: 12),
                ..._buildNumberFields(),
                if (_error != null) AppInlineError(failure: _error!),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _createStudent,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Register Student'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
