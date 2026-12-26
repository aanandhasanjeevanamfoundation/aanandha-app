import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';
import 'error_log_service.dart';
import 'profile_service.dart';
import 'push_service.dart';
import 'social_auth_service.dart';
import 'website_api.dart';

/// Sign up, login and the saved login token. Talks to /api/auth.
class AuthService extends ChangeNotifier {
  static const _tokenKey = 'authToken';

  String? _token;
  SharedPreferences? _prefs;

  bool get isLoggedIn => _token != null;

  /// The login token sent with requests that need a signed-in member.
  String? get token => _token;

  /// Opens the Login page after the saved login stopped working.
  VoidCallback? onSessionExpired;

  /// The server refused [token]: forget it, so the member can login again.
  Future<void> _expire(String token) async {
    // Several calls can fail together, or an old one can answer after a new
    // login. Only the first failure of the current token counts.
    if (token != _token) return;
    _token = null;
    notifyListeners();
    onSessionExpired?.call();
    await _prefs?.remove(_tokenKey);
  }

  Future<void> load() async {
    ApiService.onUnauthorized = _expire;
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);
    } catch (_) {
      // Without storage the member simply has to login each time.
    }
  }

  /// Creates the account and sends an OTP. Returns the test OTP when the
  /// server is in test mode (no SMS provider yet), otherwise null.
  Future<String?> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final r = await ApiService.postJson('/auth/register', {
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phone': phone,
      'password': password,
    });
    return r['devOtp'] as String?;
  }

  /// Login with email + password (no OTP). Returns false: never a new member.
  Future<bool> loginWithPassword(String email, String password) async {
    final r = await ApiService.postJson('/auth/login', {
      'email': email,
      'password': password,
    });
    await _saveLogin(r);
    // Same email + password on the website, so one account works on both.
    // A member who signed up before this was added is not on the website
    // yet: if the website does not know them, register them now.
    final u = r['user'] as Map<String, dynamic>;
    WebsiteApi.quietly('website sync', () async {
      try {
        await WebsiteApi.login(email, password);
      } catch (_) {
        await WebsiteApi.register(
          name: '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim(),
          email: email,
          whatsapp: '${u['phone'] ?? ''}',
          password: password,
        );
      }
      return null;
    });
    return r['isNew'] == true;
  }

  /// Forgot password: sends an OTP to a registered number. Returns the test
  /// OTP when the server is in test mode, otherwise null.
  Future<String?> sendResetOtp(String phone) async {
    final r = await ApiService.postJson('/auth/forgot-password', {
      'phone': phone,
    });
    return r['devOtp'] as String?;
  }

  /// Checks the OTP of the forgot-password flow. Returns the short-lived
  /// reset ticket that [resetPassword] needs.
  Future<String> verifyResetOtp(String phone, String code) async {
    final r = await ApiService.postJson('/auth/verify-reset-otp', {
      'phone': phone,
      'code': code,
    });
    return r['resetToken'] as String;
  }

  /// Sets the new password with the reset ticket. The member is logged in.
  Future<void> resetPassword(String resetToken, String newPassword) async {
    final r = await ApiService.postJson('/auth/reset-password', {
      'resetToken': resetToken,
      'password': newPassword,
    });
    await _saveLogin(r);
  }

  /// Sends a login OTP to a registered number. See [register] for the result.
  Future<String?> sendOtp(String phone) async {
    final r = await ApiService.postJson('/auth/send-otp', {'phone': phone});
    return r['devOtp'] as String?;
  }

  /// Checks the OTP, saves the login and fills in the profile.
  /// Returns true when this is the member's first login after registering.
  Future<bool> verifyOtp(String phone, String code) async {
    final r = await ApiService.postJson('/auth/verify-otp', {
      'phone': phone,
      'code': code,
    });
    await _saveLogin(r);
    return r['isNew'] == true;
  }

  /// Login with a Google or Facebook token (provider: "google"/"facebook").
  /// Returns true when the Google/Facebook account was just created.
  Future<bool> socialLogin(String provider, String token) async {
    final r = await ApiService.postJson('/auth/social', {
      'provider': provider,
      'token': token,
    });
    await _saveLogin(r);
    return r['isNew'] == true;
  }

  /// false = our own backend sends the SMS OTP (/auth/send-otp, /auth/verify-otp).
  /// true  = Firebase phone auth (blocked with "too-many-requests" on this device).
  static const useFirebaseOtp = false;

  String? _phone;
  String? _verificationId;
  ConfirmationResult? _webConfirmation; // web only
  int? _resendToken;
  Map<String, String>? _details;
  DateTime? _lastOtpAt;

  /// Forgets register details left from an earlier sign-up attempt.
  void clearPendingDetails() => _details = null;
  static const _otpCooldown = Duration(seconds: 30);

  /// Sends the OTP SMS through Firebase to a 10 digit Indian number.
  /// [details] (name, email, password) are kept for a new member and sent to
  /// the backend once the code is verified. Call again to resend.
  ///
  /// Returns the test OTP when the backend is in test mode (no SMS provider
  /// yet), otherwise null.
  Future<String?> sendPhoneOtp(
    String phone, {
    Map<String, String>? details,
  }) async {
    if (!useFirebaseOtp) {
      // Backend OTP: the server makes the code and sends the SMS itself.
      _phone = phone;
      if (details != null) _details = details;
      final d = _details;
      if (d != null) {
        try {
          return await register(
            firstName: d['firstName'] ?? '',
            lastName: d['lastName'] ?? '',
            email: d['email'] ?? '',
            phone: phone,
            password: d['password'] ?? '',
          );
        } on ApiException {
          // A failed sign-up (e.g. "already registered") must not leave its
          // details behind, or the next login would be sent as a sign-up too.
          _details = null;
          rethrow;
        }
      }
      return sendOtp(phone);
    }
    // Firebase blocks a phone that asks for codes too often ("Too many
    // tries"), so refuse a new request until the wait time has passed.
    final last = _lastOtpAt;
    if (last != null) {
      final left =
          _otpCooldown.inSeconds - DateTime.now().difference(last).inSeconds;
      if (left > 0) {
        throw ApiException('Please wait $left seconds before sending again');
      }
    }
    _lastOtpAt = DateTime.now();
    if (details != null) _details = details;
    final done = Completer<void>();
    try {
      if (kIsWeb) {
        // The browser has no SMS auto-read; Firebase shows an invisible
        // reCAPTCHA check instead.
        _webConfirmation = await FirebaseAuth.instance.signInWithPhoneNumber(
          '+91$phone',
        );
        return null;
      }
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+91$phone',
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
        verificationCompleted: (_) {}, // the member types the code instead
        verificationFailed: (e) {
          if (!done.isCompleted) done.completeError(_firebaseError(e));
        },
        codeSent: (id, token) {
          _verificationId = id;
          _resendToken = token;
          if (!done.isCompleted) done.complete();
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } catch (e) {
      if (e is FirebaseAuthException) throw _firebaseError(e);
      // Show the real reason (e.g. Firebase not started) instead of hiding it.
      final why = e is FirebaseException ? '${e.code}: ${e.message}' : '$e';
      appErrorLog.add('OTP', 'send failed. $why');
      throw ApiException('OTP could not be sent. $why');
    }
    await done.future;
    return null;
  }

  /// Checks the code with Firebase, then trades the Firebase ID token for the
  /// app's own login token from the backend (/auth/firebase).
  /// Returns true when this is the member's first login after registering.
  Future<bool> verifyPhoneOtp(String code) async {
    if (!useFirebaseOtp) {
      final phone = _phone;
      if (phone == null) throw ApiException('Send the OTP first');
      final details = _details;
      final isNew = await verifyOtp(phone, code);
      _details = null;
      // A new member is also registered on the website (source: app).
      if (details != null) {
        final name = '${details['firstName'] ?? ''} ${details['lastName'] ?? ''}'
            .trim();
        WebsiteApi.quietly(
          'website register',
          () => WebsiteApi.register(
            name: name,
            email: details['email'] ?? '',
            whatsapp: phone,
            password: details['password'] ?? '',
          ),
        );
      }
      return isNew;
    }
    final id = _verificationId;
    if (id == null && _webConfirmation == null) {
      throw ApiException('Send the OTP first');
    }
    try {
      final cred = kIsWeb
          ? await _webConfirmation!.confirm(code)
          : await FirebaseAuth.instance.signInWithCredential(
              PhoneAuthProvider.credential(verificationId: id!, smsCode: code),
            );
      final idToken = await cred.user!.getIdToken();
      final r = await ApiService.postJson('/auth/firebase', {
        'idToken': idToken,
        ...?_details,
      });
      await _saveLogin(r);
      _details = null;
      return r['isNew'] == true;
    } on FirebaseAuthException catch (e) {
      throw _firebaseError(e);
    }
  }

  ApiException _firebaseError(FirebaseAuthException e) {
    // Goes to the Error Log page and to server.log on the backend.
    appErrorLog.add('OTP', '${e.code}: ${e.message}');
    switch (e.code) {
      case 'invalid-phone-number':
        return ApiException('Enter a valid phone number');
      case 'invalid-verification-code':
        return ApiException('Wrong OTP. Try again');
      case 'session-expired':
        return ApiException('OTP expired. Tap Resend OTP');
      case 'too-many-requests':
        return ApiException('Too many tries. Please wait and try again');
      case 'network-request-failed':
        return ApiException('No internet connection');
      default:
        return ApiException(e.message ?? 'OTP failed (${e.code})');
    }
  }

  Future<void> signOut() async {
    // Not awaited: a slow or unreachable server must not hold up logout. It
    // reads the login token before it first waits, so it still has it.
    unawaited(appPush.unregister());
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    _token = null;
    await _prefs?.remove(_tokenKey);
    // The next member on this phone must not see this Google Calendar.
    await _prefs?.remove('calendarOffered');
    unawaited(SocialAuth.signOutGoogle());
    notifyListeners();
  }

  Future<void> _saveLogin(Map<String, dynamic> r) async {
    _token = r['token'] as String;
    await _prefs?.setString(_tokenKey, _token!);
    final u = r['user'] as Map<String, dynamic>;
    await appProfile.update(
      firstName: u['firstName'] as String?,
      lastName: u['lastName'] as String?,
      email: u['email'] as String?,
      phone: u['phone'] as String?,
    );
    notifyListeners();
  }
}

final appAuth = AuthService();
