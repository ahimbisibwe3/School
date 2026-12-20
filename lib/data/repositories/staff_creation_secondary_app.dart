part of 'staff_repository.dart';

extension StaffCreationSecondaryApp on StaffRepository {
  Future<FirebaseApp> _secondaryApp() async {
    for (final app in Firebase.apps) {
      if (app.name == StaffRepository._secondaryAppName) return app;
    }
    return Firebase.initializeApp(
      name: StaffRepository._secondaryAppName,
      options: Firebase.app().options,
    );
  }

  String _randomPassword() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }
}
