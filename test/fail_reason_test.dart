// حارس على سبب فشل الطلب: لازم يوصل للسيرفر زي ما المندوب اختاره من شاشة الدعم.
// قبل كده order_repo كان بيثبّت customer_no_answer، والباتش 24 بيقول إن السبب كان
// بيتسقط في الطريق فقرار الأدمن بيوقع على 'other' → cause='system' والتكلفة على سحابة.
import 'dart:async';

import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api_error.dart';
import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/order/presentation/order_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements OrderRepo {
  String? reason;
  int failCalls = 0;

  /// أكواد أخطاء السيرفر بالترتيب: كل نداء فشل بياخد واحد ويرميه، وبعدها بينجح.
  final List<String> errors;
  _FakeRepo({this.errors = const []});

  @override
  Future<Map<String, dynamic>> verify(String id, String purpose, String code,
          {double? lat, double? lng}) async =>
      {'ok': true};

  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async =>
      {'ok': true};

  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) async {
    failCalls++;
    this.reason = reason;
    if (failCalls <= errors.length) throw ApiError(errors[failCalls - 1]);
  }

  @override
  Future<void> storeProblem(String id, String note) async {}
}

Map<String, dynamic> _order() => {
      'id': 'ca7a52df-2c35-4490-afa1-0ff5d90ea061',
      'order_number': 990107,
      'status': 'out_for_delivery',
      'payment_method': 'cash',
      'total': 157.8,
      'pay_store_amount': 95,
      'collect_from_customer': 157.8,
      'paid_to_store_amount': -95,
      'store_refund_amount': 0,
      'store_name': 'مطعم تجريبي',
      'store_address': 'شارع التحرير، سموحة',
      'store_phone': '01000000000',
      'store_lat': 31.2001,
      'store_lng': 29.9187,
      'customer_name': 'أحمد',
      'customer_phone': '01000000125',
      'delivery_address': 'شارع اختبار ١',
      'delivery_lat': 31.2217,
      'delivery_lng': 29.9187,
      'arrived_store_at': '2026-12-07T23:44:39.000Z',
      'pickup_verified_at': '2026-12-07T23:44:52.000Z',
      'arrived_customer_at': null,
      'items': [
        {'name': 'بيتزا مارجريتا', 'qty': 1, 'price': 95},
      ],
      'courier_pay': {
        'parts': {'pickup_fee': 5, 'pickup_distance': 0, 'delivery_fee': 28, 'delivery_distance': 4.8},
        'km': {'pickup': 0, 'delivery': 2.4},
        'rates': {'pickup_fee': 5, 'per_km_pickup': 2, 'delivery_fee': 28, 'per_km_delivery': 2, 'currency': 'EGP'},
        'total': 57.8,
        'currency': 'EGP',
      },
    };

Future<GlobalKey<OrderPanelState>> _pump(WidgetTester t, OrderRepo repo,
    {Future<void> Function()? onChanged}) async {
  SharedPreferences.setMockInitialValues({});
  final key = GlobalKey<OrderPanelState>();
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: OrderPanel(key: key, order: _order(), onChanged: onChanged ?? () async {}, repo: repo),
      ),
    ),
  );
  await t.pump();
  return key;
}

void main() {
  test('قايمة الأسباب في التطبيق هي نفس قايمة السيرفر، ولكل سبب اسم بيتعرض', () {
    expect(failReasons, [
      'customer_no_answer',
      'customer_refused',
      'wrong_address',
      'store_closed',
      'store_problem',
      'other',
    ]);
    expect(kFailReasonLabels.keys.toList(), failReasons);
  });

  testWidgets('المندوب بيختار السبب، والتطبيق بيبعته زي ما هو', (t) async {
    final repo = _FakeRepo();
    final key = await _pump(t, repo);

    unawaited(key.currentState!.fail());
    await t.pumpAndSettle();
    expect(find.text(kFailReasonTitle), findsOneWidget);

    await t.tap(find.text(kFailReasonLabels['wrong_address']!));
    // النداء بيعدي على قراية الموقع (قناة بلوجن) قبل ما يوصل للسيرفر، زي باقي الاختبارات.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle();

    expect(repo.failCalls, 1);
    expect(repo.reason, 'wrong_address',
        reason: 'السبب المختار هو اللي يروح للسيرفر، مش customer_no_answer الثابت');
  });

  testWidgets('لو المندوب لغى، مفيش طلب فشل بيتبعت', (t) async {
    final repo = _FakeRepo();
    final key = await _pump(t, repo);

    unawaited(key.currentState!.fail());
    await t.pumpAndSettle();
    await t.tap(find.text(kCancel).last);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle();

    expect(repo.failCalls, 0);
  });

  testWidgets('السيرفر رفض السبب: نافذة الاختيار بترجع والرسالة بتشرح السبب',
      (t) async {
    final repo = _FakeRepo(errors: ['FAIL_REASON_REQUIRED']);
    final key = await _pump(t, repo);

    unawaited(key.currentState!.fail());
    await t.pumpAndSettle();
    await t.tap(find.text(kFailReasonLabels['wrong_address']!));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle();

    expect(repo.failCalls, 1);
    expect(find.text(kFailReasonRequired), findsOneWidget,
        reason: 'المندوب لازم يعرف إن السبب اترفض');
    expect(find.text(kFailReasonTitle), findsOneWidget,
        reason: 'لازم نافذة اختيار السبب ترجع بدل ما الطلب يضيع');

    await t.tap(find.text(kFailReasonLabels['customer_refused']!));
    // قراية الموقع قبل الكود بقت أسرع (quickPosition بدل currentPosition)، فالتوقيت
    // الثابت مكانش بيلحق النداء التاني. بنستنى وصول النداء نفسه بدل ما نخمّن مدة.
    for (var i = 0; i < 20 && repo.failCalls < 2; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    await t.pumpAndSettle();

    expect(repo.failCalls, 2);
    expect(repo.reason, 'customer_refused',
        reason: 'السبب التاني اللي المندوب اختاره هو اللي يروح للسيرفر');
    expect(find.text(kFailReasonTitle), findsNothing);
  });

  testWidgets('الطلب مش قابل للفشل: رسالة واضحة وتحديث الشل من غير نافذة تانية',
      (t) async {
    final repo = _FakeRepo(errors: ['INVALID_STATUS_TRANSITION']);
    var refreshes = 0;
    final key = await _pump(t, repo, onChanged: () async => refreshes++);

    unawaited(key.currentState!.fail());
    await t.pumpAndSettle();
    await t.tap(find.text(kFailReasonLabels['wrong_address']!));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pumpAndSettle();

    expect(repo.failCalls, 1);
    expect(find.text(kFailNotAllowed), findsOneWidget);
    expect(refreshes, 1,
        reason: 'الشل لازم يعيد جلب الطلب عشان الشاشة تتفق مع السيرفر');
    expect(find.text(kFailReasonTitle), findsNothing,
        reason: 'مفيش لازمة نعيد الاختيار والطلب مش في حالة تسمح بالفشل');
  });
}
