import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/social_config.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Google and Facebook login. Each call returns true when the member is a
/// first-time user (so the app can open the Profile page), false for a
/// returning member, and throws [ApiException] with a message to show.
class SocialAuth {
  static bool _googleReady = false;

  /// Sets up Google sign in once; also used for Google Calendar access.
  static Future<void> ensureGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: googleServerClientId,
    );
    _googleReady = true;
  }

  /// Forgets the Google account, so its calendar is no longer read.
  static Future<void> signOutGoogle() async {
    try {
      await ensureGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google was never used here, or is not available.
    }
  }

  static Future<bool> google() async {
    if (googleServerClientId.isEmpty) {
      throw ApiException(
        'Google login is not set up yet. Add the Google client ID first.',
        code: 'not_configured',
      );
    }
    try {
      await ensureGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw ApiException('Google did not return a login token. Try again.');
      }
      return await appAuth.socialLogin('google', idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw ApiException('Google login was cancelled', code: 'cancelled');
      }
      throw ApiException(
        'Google login failed: ${e.description ?? e.code.name}',
      );
    }
  }

  static Future<bool> facebook() async {
    if (!facebookConfigured) {
      throw ApiException(
        'Facebook login is not set up yet. Add the Facebook app keys first.',
        code: 'not_configured',
      );
    }
    final result = await FacebookAuth.instance.login(
      permissions: ['public_profile', 'email'],
    );
    switch (result.status) {
      case LoginStatus.success:
        return appAuth.socialLogin('facebook', result.accessToken!.tokenString);
      case LoginStatus.cancelled:
        throw ApiException('Facebook login was cancelled', code: 'cancelled');
      default:
        throw ApiException('Facebook login failed: ${result.message ?? ''}');
    }
  }
}
