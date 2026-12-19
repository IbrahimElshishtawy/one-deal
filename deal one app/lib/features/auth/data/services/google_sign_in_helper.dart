import 'package:google_sign_in/google_sign_in.dart';

/// Helper for native Google Sign-In using `google_sign_in`.
class GoogleSignInHelper {
  static const String _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static bool _initialized = false;

  /// Signs in with Google and returns the ID token, or `null` if cancelled.
  static Future<String?> signInAndGetIdToken() async {
    if (!_initialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: _serverClientId.isNotEmpty ? _serverClientId : null,
      );
      _initialized = true;
    }

    final account = await GoogleSignIn.instance.authenticate();
    return account.authentication.idToken;
  }
}
