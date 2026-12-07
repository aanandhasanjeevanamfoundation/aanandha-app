import 'package:flutter_test/flutter_test.dart';

import 'package:as_foundation_app/services/api_service.dart';

void main() {
  test('server address is normalised to http://host:port/api', () {
    const want = 'http://192.168.31.6:3000/api';
    expect(ApiService.normalizeServer('192.168.31.6'), want);
    expect(ApiService.normalizeServer(' 192.168.31.6:3000 '), want);
    expect(ApiService.normalizeServer('http://192.168.31.6:3000'), want);
    expect(ApiService.normalizeServer('http://192.168.31.6:3000/api/'), want);
    expect(
      ApiService.normalizeServer('https://x.example.com'),
      'https://x.example.com:3000/api',
    );
  });
}
