// ثلاث حالات عرض بلّغ عنها المختبر على اللايف:
// ١) كارت العرض بيطبع «مسافة التوصيل: - كم» لما السيرفر يبعت null.
// ٢) مبلغ التاجر لازم يتعرض مطلق وبصيغة «اتسلّم للمتجر»، لأن الـAPI بيرجّعه بالسالب.
// ٣) زر «حدّث موقعي» كان ساكت لو الكيوبت مشغول.
import 'dart:async';

import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/order/presentation/order_panel.dart';
import 'package:courier/features/history/presentation/history_list.dart';
import 'package:courier/features/wallet/presentation/balance_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements OrderRepo {
  @override
  Future<Map<String, dynamic>> verify(
    String id,
    String purpose,
    String code, {
    double? lat,
    double? lng,
  }) async => {'ok': true};
  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async => {
    'ok': true,
  };
  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) async {}
  @override
  Future<void> storeProblem(String id, String note) async {}
}

Map<String, dynamic> _order({Object? paidToStore = -95}) => {
  'id': 'ca7a52df-2c35-4490-afa1-0ff5d90ea061',
  'order_number': 990107,
  'status': 'out_for_delivery',
  'payment_method': 'cash',
  'total': 157.8,
  'pay_store_amount': 95,
  'collect_from_customer': 157.8,
  'paid_to_store_amount': paidToStore,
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
    'parts': {
      'pickup_fee': 5,
      'pickup_distance': 0,
      'delivery_fee': 28,
      'delivery_distance': 4.8,
    },
    'km': {'pickup': 0, 'delivery': 2.4},
    'rates': {
      'pickup_fee': 5,
      'per_km_pickup': 2,
      'delivery_fee': 28,
      'per_km_delivery': 2,
      'currency': 'EGP',
    },
    'total': 57.8,
    'currency': 'EGP',
  },
};

void main() {
  test('مسافة التوصيل الناقصة بتتعرض «مش متاح» مش شرطة', () {
    expect(deliveryDistanceLine(null), '$kDeliveryDistance: $kNotAvailable');
    expect(deliveryDistanceLine('null'), '$kDeliveryDistance: $kNotAvailable');
    expect(deliveryDistanceLine(2.4), '$kDeliveryDistance: 2.4 كم');
  });

  test('مبلغ التاجر بصيغة «اتسلّم للمتجر»', () {
    expect(paidToStore('95 ج'), 'اتسلّم للمتجر: 95 ج');
  });

  testWidgets('مبلغ التاجر بيظهر موجب على البانل رغم إن الـAPI بيرجّعه سالب', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: OrderPanel(
            order: _order(paidToStore: -95),
            onChanged: () async {},
            repo: _FakeRepo(),
            sendLocationFn: () async => LocationSend.sent,
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text('اتسلّم للمتجر: 95 ج'), findsOneWidget);
    expect(find.textContaining('-95'), findsNothing);
  });

  testWidgets('زر حدّث موقعي بيقول إنه بيبعت لما الكيوبت يبقى مشغول', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final gate = Completer<LocationSend>();
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: OrderPanel(
            order: _order(),
            onChanged: () async {},
            repo: _FakeRepo(),
            sendLocationFn: () => gate.future,
          ),
        ),
      ),
    );
    await t.pump();

    await t.tap(find.text(kRefreshLocation));
    await t.pump();
    await t.tap(find.text(kRefreshLocation));
    await t.pump();
    expect(find.text(kSendingLocationNow), findsOneWidget);

    gate.complete(LocationSend.sent);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('مكونات أجر آخر ٥ طلبات مجموعها يساوي الإجمالي المعروض', (t) async {
    // نفس رد الـAPI الحقيقي للمندوب التجريبي: ٦ مكونات مجموعها 200.00،
    // والتطبيق كان بيعرض ٤ بس (136.68) ويحط الإجمالي 200 تحتها.
    const parts = <String, dynamic>{
      'n': 5,
      'pickup_fee': '25.00',
      'pickup_distance': '13.56',
      'delivery_fee': '84.00',
      'delivery_distance': '14.12',
      'order_fee': '60.00',
      'return_distance': '3.32',
      'total': '200.00',
    };
    const balance = <String, dynamic>{
      'order_money': 226,
      'sahaba_fee': 843.58,
      'courier_pay': -1070.46,
      'net': -0.88,
    };
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: BalanceBoxes(balance, parts: parts),
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.text('$kPayPartsOrderFee: 60 ج'), findsOneWidget);
    expect(find.text('$kPayPartsReturnDistance: 3.32 ج'), findsOneWidget);
    expect(find.text('$kPayPartsTotal: 200 ج'), findsOneWidget);
    final sum = 13.56 + 25 + 14.12 + 84 + 60 + 3.32;
    expect(sum, closeTo(200.00, 0.001));
    expect(find.textContaining('136.68'), findsNothing);
  });

  testWidgets('صف الطلب بياخد التاريخ من closed_at، ولو مش موجود مايتكسرش', (
    t,
  ) async {
    Map<String, dynamic> row(String num, Object? closedAt) => {
      'order_number': num,
      'store_name': 'مطعم تجريبي',
      'courier_fee': 59,
      'status': 'delivered',
      'closed_at': closedAt,
      'courier_pay': {'kind': 'delivered', 'total': 59},
    };
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: HistoryList(
              preview: [row('355', '2026-12-08T01:35:45.245Z'), row('990107', null)],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    // اللي عنده closed_at بيظهر جنبه اليوم والساعة، واللي من غير closed_at بيفضل رقم بس.
    expect(find.textContaining('#355 · '), findsOneWidget);
    expect(find.text('#990107'), findsOneWidget);
  });
}
