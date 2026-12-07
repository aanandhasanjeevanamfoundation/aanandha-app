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

  static Future<bool> google() async {
    if (googleServerClientId.isEmpty) {
      throw ApiException(
        'Google login is not set up yet. Add the Google client ID first.',
        code: 'not_configured',
      );
    }
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(
          serverClientId: googleServerClientId,
        );
        _googleReady = true;
      }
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
