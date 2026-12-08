import 'package:as_foundation_app/services/api_service.dart';
import 'package:as_foundation_app/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('A 401 reply clears the saved login, only once', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'authToken': 'old'});
    await appAuth.load();
    var asked = 0;
    appAuth.onSessionExpired = () => asked++;

    final server = MockClient(
      (_) async => http.Response(
        '{"error":"unauthorized","message":"Please login again"}',
        401,
      ),
    );
    await http.runWithClient(() async {
      for (final call in [
        () => ApiService.getList('/communities', token: 'old'),
        () => ApiService.getJson('/communities/me', token: 'old'),
      ]) {
        await expectLater(call(), throwsA(isA<ApiException>()));
      }
    }, () => server);

    expect(appAuth.isLoggedIn, isFalse);
    expect(asked, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('authToken'), isNull);
  });
}
