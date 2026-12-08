// حراس على سياسة النداء: إعادة محاولة واحدة للشبكة بس، مفيش إعادة على timeout،
// refresh مرة واحدة للـ401، كاش آخر /me معلّم إنه قديم ومقفول عنه الأكشن،
// وbackoff تصاعدي بدل اللف كل ٣ ثواني على سيرفر واقع.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api.dart';
import 'package:courier/core/storage/me_cache.dart';
import 'package:courier/features/home/domain/courier_repo.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const courierA = '04b856be-b281-434b-8696-c510779ed18a';
const courierB = '11111111-2222-3333-4444-555555555555';

String jwt(String sub) {
  String enc(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${enc({'alg': 'none'})}.${enc({'sub': sub})}.sig';
}

Map<String, dynamic> meOf(String id) => {
  'courier': {
    'id': id,
    'name': 'أحمد',
    'number': 12,
    'is_available': true,
    'location_ok': true,
  },
  'balance': {'net': 136.68, 'debt_warning': false, 'debt_blocked': false},
  'location_seconds': 45,
  'server_time': '2026-12-08T10:00:00Z',
};

Map<String, dynamic> meWithOrder(String id) => {
  ...meOf(id),
  'order': {
    'id': 'ca7a52df-2c35-4490-afa1-0ff5d90ea061',
    'order_number': 334,
    'status': 'ready',
    'payment_method': 'cash',
    'total': 125.0,
    'pay_store_amount': 100,
    'collect_from_customer': 125,
    'store_name': 'مطعم الشام',
    'customer_name': 'أحمد',
    'items': [
      {'name': 'شاورما فراخ', 'qty': 2, 'price': 60},
    ],
  },
};

class _Repo implements CourierRepo {
  _Repo(this.reply);
  final Future<Map<String, dynamic>> Function() reply;
  int calls = 0;

  @override
  Future<Map<String, dynamic>> me() {
    calls++;
    return reply();
  }

  @override
  Future<void> setAvailable(bool available) async {}

  @override
  Future<void> offerAction(String orderId, String action) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Api.token = null;
    // الـrealtime بيسأل الـsecure storage؛ في الاختبار بيرجع فاضي بدل ما يرمي.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null,
        );
  });

  group('pollSeconds', () {
    test('أول ٣٠ ثانية من غير بيانات: كل ٣ ثواني', () {
      expect(
        pollSeconds(first: true, web: true, failStreak: 0, hasData: false),
        3,
      );
    });

    test('الويب فيه بيانات: ٤ ثواني، وأندرويد ٦٠', () {
      expect(
        pollSeconds(first: false, web: true, failStreak: 0, hasData: true),
        4,
      );
      expect(
        pollSeconds(first: false, web: false, failStreak: 0, hasData: true),
        60,
      );
    });

    test('فشل متتالي: ٦ → ١٢ → ٣٠ → ٦٠ وسقف ٦٠', () {
      int at(int streak) =>
          pollSeconds(first: false, web: true, failStreak: streak, hasData: true);
      expect([at(1), at(2), at(3), at(4), at(9)], [6, 12, 30, 60, 60]);
    });

    test('الـbackoff بيمنع الدورة السريعة حتى في أول ٣٠ ثانية', () {
      expect(
        pollSeconds(first: true, web: true, failStreak: 1, hasData: false),
        6,
      );
    });
  });

  group('shouldRetryGet', () {
    test('خطأ شبكة: إعادة واحدة مسموحة', () {
      expect(
        Api.shouldRetryGet(const SocketException('down'), afterRefresh: false),
        isTrue,
      );
    });

    test('timeout: مفيش إعادة', () {
      expect(
        Api.shouldRetryGet(TimeoutException('slow'), afterRefresh: false),
        isFalse,
      );
    });

    test('بعد refresh: مفيش إعادة شبكة تانية', () {
      expect(
        Api.shouldRetryGet(const SocketException('down'), afterRefresh: true),
        isFalse,
      );
    });
  });

  group('كاش /me', () {
    test('بيتحفظ وبيتقرأ لنفس المندوب', () async {
      await saveMeCache(meOf(courierA));
      final got = await readMeCache(courierId: courierA);
      expect(got?['courier']?['id'], courierA);
      expect(await readMeCacheAt(), isNotNull);
    });

    test('مش بيتعرض لمندوب تاني', () async {
      await saveMeCache(meOf(courierA));
      expect(await readMeCache(courierId: courierB), isNull);
    });

    test('بيتمسح مع الخروج', () async {
      await saveMeCache(meOf(courierA));
      await clearMeCache();
      expect(await readMeCache(courierId: courierA), isNull);
    });

    test('id المندوب بيتقرأ من التوكن', () {
      expect(courierIdFromToken(jwt(courierA)), courierA);
      expect(courierIdFromToken('مش-توكن'), isNull);
      expect(courierIdFromToken(null), isNull);
    });
  });

  group('HomeCubit: الكاش', () {
    test('كاش موجود + فشل أول رد: بيعرض المحفوظ معلّم إنه قديم', () async {
      await saveMeCache(meOf(courierA));
      Api.token = jwt(courierA);
      final repo = _Repo(() async => throw const SocketException('down'));
      final c = HomeCubit(repo: repo);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(c.state.me?['courier']?['id'], courierA);
      expect(c.state.stale, isTrue);
      expect(c.state.error, isNotNull);
      expect(repo.calls, greaterThanOrEqualTo(1));
      await c.close();
    });

    test('مفيش كاش: مفيش عرض ومفيش تعليم', () async {
      Api.token = jwt(courierA);
      final repo = _Repo(() async => throw const SocketException('down'));
      final c = HomeCubit(repo: repo);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(c.state.me, isNull);
      expect(c.state.stale, isFalse);
      await c.close();
    });

    test('كاش مندوب تاني مابيتعرضش', () async {
      await saveMeCache(meOf(courierA));
      Api.token = jwt(courierB);
      final repo = _Repo(() async => throw const SocketException('down'));
      final c = HomeCubit(repo: repo);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(c.state.me, isNull);
      await c.close();
    });

    test('أول رد ناجح: التعليم بيروح والكاش بيتكتب', () async {
      Api.token = jwt(courierA);
      final repo = _Repo(() async => meOf(courierA));
      final c = HomeCubit(repo: repo);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(c.state.stale, isFalse);
      expect(c.state.me?['courier']?['id'], courierA);
      expect(await readMeCache(courierId: courierA), isNotNull);
      await c.close();
    });
  });

  test('فشل مستمر: أول ٣٠ ثانية ٣ نداءات (قبل: ١١)', () {
    // القديم: كل ٣ ثواني في أول ٣٠ ثانية = ١ + ١٠ = ١١ نداء، وكل نداء ممكن يعلق
    // لحد ٤٠ ثانية. الجديد: ٦ ثم ١٢ ثم ٣٠ = ٣ نداءات في نفس المدة.
    var calls = 0;
    fakeAsync((async) {
      SharedPreferences.setMockInitialValues({});
      Api.token = jwt(courierA);
      final repo = _Repo(() async {
        calls++;
        throw const SocketException('down');
      });
      final c = HomeCubit(repo: repo);
      async.elapse(const Duration(seconds: 30));
      expect(calls, 3, reason: 'نداء عند ٠ و٦ و١٨ ثانية');
      c.close();
    });
  });

  testWidgets('كاش على الشاشة: «بيتحدّث…» + الأكشن مقفول', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ShellPage(
          previewMe: meWithOrder(courierA),
          previewIsStale: true,
          courierRepo: _Repo(() async => meWithOrder(courierA)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text(kCachedNotice), findsOneWidget);
    expect(find.text(kActionsLocked), findsOneWidget);
    final absorbing = tester
        .widgetList<AbsorbPointer>(find.byType(AbsorbPointer))
        .where((w) => w.absorbing);
    expect(absorbing, isNotEmpty, reason: 'أزرار الطلب لازم تكون مقفولة');
  });

  testWidgets('بيانات حية: مفيش تعليم ومفيش قفل', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ShellPage(
          previewMe: meWithOrder(courierA),
          courierRepo: _Repo(() async => meWithOrder(courierA)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text(kCachedNotice), findsNothing);
    expect(find.text(kActionsLocked), findsNothing);
    final absorbing = tester
        .widgetList<AbsorbPointer>(find.byType(AbsorbPointer))
        .where((w) => w.absorbing);
    expect(absorbing, isEmpty);
  });
}
