// ignore_for_file: invalid_use_of_protected_member
part of 'staff_awaiting_screen.dart';

extension _StaffAwaitingScreenStateResend on _StaffAwaitingScreenState {
  Future<void> _resend() async {
    setState(() => _busy = true);
    try {
      await context.read<AuthProvider>().resendVerification();
      _say('A new link was sent.');
    } on AppFailure catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Could not send. Try again later.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
