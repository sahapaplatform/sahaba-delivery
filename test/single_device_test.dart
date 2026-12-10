// جهاز واحد للمندوب (صف 64e38842 · قرار صاحب المشروع «لأ — جهاز واحد بس»):
// الدخول من جهاز تاني بيقفل الجلسة القديمة، والجهاز القديم لازم:
// ١) ياخد سبب الرفض من السيرفر (session_replaced) مش «الجلسة انتهت» العامة،
// ٢) يتسجّل خروجه ويرجع لشاشة التفعيل — على أي نداء، مش على /me بس.
import 'dart:convert';

import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api.dart';
import 'package:courier/core/network/api_error.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الـsecure storage مالوش platform channel في الاختبارات.
void _mockSecureStore() {
  const ch = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(ch, (call) async => null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _mockSecureStore();
    Api.token = 'old-device-token';
    Api.signOutReason = null;
    Api.onSignedOut = null;
  });

  tearDown(() {
    Api.token = null;
    Api.signOutReason = null;
    Api.onSignedOut = null;
  });

  test(
    'دخول أول / تجديد عادي: 401 مرة، تجديد ناجح، النداء بينجح ومفيش خروج',
    () async {
      var meCalls = 0;
      var signedOut = 0;
      Api.onSignedOut = () => signedOut++;
      Api.httpClient = MockClient((req) async {
        if (req.url.path.endsWith('courier/refresh')) {
          return http.Response(jsonEncode({'token': 'fresh-token'}), 200);
        }
        meCalls++;
        if (meCalls == 1) {
          return http.Response(
            jsonEncode({
              'error': 'UNAUTHENTICATED',
              'reason': 'session_expired',
            }),
            401,
          );
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final res = await Api.call('GET', 'courier/me');
      expect(res, {'ok': true});
      expect(Api.token, 'fresh-token');
      expect(signedOut, 0);
      expect(Api.signOutReason, isNull);
    },
  );

  test(
    'جهاز تاني فتح الحساب: 401 + session_replaced = خروج بسبب ورسالة عربية',
    () async {
      var signedOut = 0;
      Api.onSignedOut = () => signedOut++;
      Api.httpClient = MockClient(
        (req) async => http.Response(
          jsonEncode({
            'error': 'UNAUTHENTICATED',
            'reason': 'session_replaced',
          }),
          401,
        ),
      );

      Object? thrown;
      try {
        await Api.call('GET', 'courier/me');
      } catch (e) {
        thrown = e;
      }
      expect(thrown, isA<ApiError>());
      expect((thrown as ApiError).reason, 'session_replaced');
      expect(errText(thrown), kSessionReplaced);
      expect(signedOut, 1, reason: 'الجذر لازم يرجع لشاشة التفعيل');
      expect(Api.signOutReason, 'session_replaced');
      expect(Api.token, isNull);
    },
  );

  test('الرفض على نداء عادي (مش /me) بيسجّل خروج برضه', () async {
    var signedOut = 0;
    Api.onSignedOut = () => signedOut++;
    Api.httpClient = MockClient(
      (req) async => http.Response(
        jsonEncode({'error': 'UNAUTHENTICATED', 'reason': 'session_replaced'}),
        401,
      ),
    );

    await expectLater(
      Api.call('POST', 'courier/available', body: {'available': true}),
      throwsA(isA<ApiError>()),
    );
    expect(signedOut, 1);
    expect(Api.signOutReason, 'session_replaced');
  });

  test('401 بعد تجديد ناجح برضه بيسجّل خروج (مش يفضل عالق)', () async {
    var signedOut = 0;
    Api.onSignedOut = () => signedOut++;
    Api.httpClient = MockClient((req) async {
      if (req.url.path.endsWith('courier/refresh')) {
        return http.Response(jsonEncode({'token': 'fresh-token'}), 200);
      }
      // جهاز تاني دخل في نفس اللحظة: حتى التوكن الجديد بقى قديم.
      return http.Response(
        jsonEncode({'error': 'UNAUTHENTICATED', 'reason': 'session_replaced'}),
        401,
      );
    });

    await expectLater(Api.call('GET', 'courier/me'), throwsA(isA<ApiError>()));
    expect(signedOut, 1);
    expect(Api.signOutReason, 'session_replaced');
  });

  test('خروج المندوب بنفسه: مفيش سبب، فمفيش رسالة رفض', () async {
    var signedOut = 0;
    Api.onSignedOut = () => signedOut++;
    await Api.forceLogout();
    expect(signedOut, 1);
    expect(Api.signOutReason, isNull);
    expect(Api.token, isNull);
  });
}
