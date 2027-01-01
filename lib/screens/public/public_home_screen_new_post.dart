// ignore_for_file: invalid_use_of_protected_member
part of 'public_home_screen.dart';

extension _PublicHomeScreenStateNewPost on _PublicHomeScreenState {
  Future<void> _newPost() async {
    final posted = await context.push<bool>(AppRoutes.publicNew);
    if (posted == true && mounted) setState(() => _refreshToken++);
  }

  Future<void> _review() async {
    await context.push(AppRoutes.publicReview);
    if (mounted) setState(() => _refreshToken++);
  }

  Future<void> _openLog() async {
    await context.push(AppRoutes.publicLog);
    if (mounted) setState(() => _refreshToken++);
  }
}
