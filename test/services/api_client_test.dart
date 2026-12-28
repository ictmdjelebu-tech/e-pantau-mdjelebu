import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smarttracking_app/services/api_client.dart';

void main() {
  late ApiClient api;
  late List<http.BaseRequest> requests;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    api = ApiClient.instance;
    await api.init();
    await api.setBaseUrl('https://script.google.com/macros/s/TEST/exec');
    await api.setToken('tok123');
    api.retryDelay = (_) => Duration.zero; // no real waiting in tests
    requests = [];
  });

  MockClient serve(http.Response Function(http.Request req) handler) => MockClient((req) async {
        requests.add(req);
        return handler(req);
      });

  test('posts action, token and params as text/plain and follows the Apps Script redirect', () async {
    api.httpClient = serve((req) {
      if (req.method == 'POST') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['action'], 'tasks.list');
        expect(body['token'], 'tok123');
        expect(body['params'], {'openOnly': true});
        expect(req.headers['Content-Type'], startsWith('text/plain'));
        return http.Response('', 302, headers: {'location': 'https://script.googleusercontent.com/echo?x=1'});
      }
      expect(req.url.host, 'script.googleusercontent.com');
      return http.Response(jsonEncode({'ok': true, 'data': [1, 2, 3]}), 200);
    });

    final data = await api.call('tasks.list', {'openOnly': true});
    expect(data, [1, 2, 3]);
    expect(requests.map((r) => r.method), ['POST', 'GET']);
  });

  test('server errors surface as ApiException with the Malay message', () async {
    api.httpClient = serve((_) => http.Response(jsonEncode({'ok': false, 'error': 'Tugasan ini telah ditutup.'}), 200));
    expect(
      () => api.call('reports.submit'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Tugasan ini telah ditutup.')),
    );
  });

  test('AUTH errors clear the saved token and notify the app', () async {
    var signedOut = false;
    api.onUnauthorized = () => signedOut = true;
    api.httpClient = serve((_) => http.Response(jsonEncode({'ok': false, 'error': 'Sesi tamat.', 'code': 'AUTH'}), 200));

    await expectLater(api.call('auth.me'), throwsA(isA<ApiException>().having((e) => e.isAuthError, 'isAuthError', true)));
    expect(signedOut, isTrue);
    expect(api.token, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('epantau_token'), isNull);
  });

  test('an HTML page (e.g. web app not shared with Anyone) gives a helpful message', () async {
    api.httpClient = serve((_) => http.Response('<html>Sign in</html>', 200));
    expect(() => api.call('auth.me'), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Anyone'))));
  });

  test('a redirect to Google sign-in explains the "Anyone" access setting', () async {
    api.httpClient = serve((req) {
      if (req.method == 'POST') {
        return http.Response('', 302, headers: {'location': 'https://script.googleusercontent.com/echo?x=1'});
      }
      return http.Response('', 302, headers: {'location': 'https://accounts.google.com/ServiceLogin?continue=x'});
    });
    await expectLater(
      api.call('auth.login'),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'ACCESS')
          .having((e) => e.message, 'message', contains('Anyone'))),
    );
    expect(requests.map((r) => r.method), ['POST', 'GET']);
  });

  test('network failure after all retries', () async {
    var attempts = 0;
    api.httpClient = MockClient((_) async {
      attempts++;
      throw http.ClientException('offline');
    });
    await expectLater(api.call('auth.me'), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Tiada sambungan'))));
    expect(attempts, ApiClient.maxAttempts);
  });

  test('a dropped connection is retried with the same requestId', () async {
    final ids = <String>[];
    var attempts = 0;
    api.httpClient = MockClient((req) async {
      attempts++;
      ids.add((jsonDecode(req.body) as Map<String, dynamic>)['requestId'] as String);
      if (attempts == 1) throw http.ClientException('connection reset');
      return http.Response(jsonEncode({'ok': true, 'data': 'saved'}), 200);
    });
    expect(await api.call('issues.create', {'title': 'Lampu rosak'}), 'saved');
    expect(attempts, 2);
    expect(ids.toSet().length, 1, reason: 'every attempt must carry the same requestId');
    expect(ids.first, matches(RegExp(r'^[0-9a-f]{32}$')));
  });

  test('HTTP 503 is retried; a server "ok: false" answer is not', () async {
    var attempts = 0;
    api.httpClient = MockClient((_) async {
      attempts++;
      if (attempts < 3) return http.Response('busy', 503);
      return http.Response(jsonEncode({'ok': false, 'error': 'Tugasan ini telah ditutup.'}), 200);
    });
    await expectLater(api.call('tasks.updateStatus'), throwsA(isA<ApiException>()));
    expect(attempts, 3);
  });

  test('each call gets its own requestId', () async {
    final ids = <String>[];
    api.httpClient = MockClient((req) async {
      ids.add((jsonDecode(req.body) as Map<String, dynamic>)['requestId'] as String);
      return http.Response(jsonEncode({'ok': true, 'data': null}), 200);
    });
    await api.call('a');
    await api.call('b');
    expect(ids[0], isNot(ids[1]));
  });

  test('retry waits grow: about 1 s, 2 s, 4 s', () {
    for (final (attempt, base) in [(1, 1000), (2, 2000), (3, 4000)]) {
      final ms = ApiClient.defaultRetryDelay(attempt).inMilliseconds;
      expect(ms, inInclusiveRange(base, base * 1.3));
    }
  });
}
