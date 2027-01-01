part of 'student_claim_view.dart';

extension _StudentClaimViewStateSubmit on _StudentClaimViewState {
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<StudentProvider>().submitLink(
      admissionNumber: _number.text,
      fullNames: _names.text,
      code: _code.text,
    );
  }
}
