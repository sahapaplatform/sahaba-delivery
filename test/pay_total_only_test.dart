// قرار أحمد ٩ ديسمبر ٢٠٢٦: بانل الطلب الحالي يعرض أجر المندوب كرقم إجمالي واحد بس،
// قبل القبول وبعده. التفصيل بأربع بنود مكانه صفحة تفاصيل الطلب في السجل والمحفظة.
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/order/presentation/order_panel.dart';
import 'package:courier/features/order/presentation/pay_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements OrderRepo {
  @override
  Future<Map<String, dynamic>> verify(String id, String purpose, String code,
          {double? lat, double? lng}) async =>
      {'ok': true};
  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async => {'ok': true};
  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) async {}
  @override
  Future<void> storeProblem(String id, String note) async {}
}

Map<String, dynamic> _pay() => {
      'parts': {
        'pickup_fee': 5,
        'pickup_distance': 4,
        'delivery_fee': 28,
        'delivery_distance': 10,
        'return_distance': 0,
      },
      'km': {'pickup': 2, 'delivery': 5},
      'rates': {'pickup_fee': 5, 'per_km_pickup': 2, 'delivery_fee': 28, 'per_km_delivery': 2, 'currency': 'EGP'},
      'total': 47,
      'currency': 'EGP',
      'governorate': '3',
    };

Map<String, dynamic> _order({required bool pickedUp}) => {
      'id': '11111111-1111-1111-1111-111111111111',
      'order_number': 4242,
      'status': pickedUp ? 'out_for_delivery' : 'ready',
      'payment_method': 'cash',
      'total': 125.0,
      'pay_store_amount': 100,
      'collect_from_customer': 125,
      'paid_to_store_amount': pickedUp ? -100 : 0,
      'store_refund_amount': 0,
      'store_name': 'مطعم الشام',
      'store_address': 'شارع 7، سموحة',
      'store_phone': '01000000000',
      'store_lat': 31.2,
      'store_lng': 29.9,
      'customer_name': 'أحمد',
      'customer_phone': '01100000000',
      'delivery_address': 'شارع 9، سيدي جابر',
      'delivery_lat': 31.21,
      'delivery_lng': 29.95,
      'arrived_store_at': '2026-12-07T15:00:00Z',
      'pickup_verified_at': pickedUp ? '2026-12-07T15:05:00Z' : null,
      'arrived_customer_at': null,
      'courier_pay': _pay(),
      'items': [
        {'name': 'شاورما', 'qty': 2, 'variant': 'كبير', 'notes': ''},
      ],
    };

Future<void> _pump(WidgetTester t, Map<String, dynamic> o) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(412, 915);
  t.view.devicePixelRatio = 1.0;
  await t.pumpWidget(MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: OrderPanel(order: o, onChanged: () async {}, repo: _FakeRepo()))),
  ));
  await t.pump(const Duration(milliseconds: 200));
}

void main() {
  testWidgets('قبل القبول: الإجمالي بس من غير بنود', (t) async {
    await _pump(t, _order(pickedUp: false));
    expect(find.text(kYourExpectedPay), findsOneWidget);
    expect(find.textContaining('47'), findsWidgets);
    expect(find.textContaining(kPayPickupDistance), findsNothing);
    expect(find.textContaining(kPayDeliveryDistance), findsNothing);
  });

  testWidgets('بعد القبول: الإجمالي بس برضو — التفصيل مش في البانل', (t) async {
    await _pump(t, _order(pickedUp: true));
    expect(find.text(kYourPay), findsOneWidget);
    expect(find.textContaining(kPayPickupDistance), findsNothing);
    expect(find.textContaining(kPayDeliveryDistance), findsNothing);
    expect(find.textContaining(kPayPickup), findsNothing);
    expect(find.textContaining(kPayDelivery), findsNothing);
  });

  testWidgets('دالة البلوك لسه بتطلع التفصيل لما تتطلب (لأي شاشة تانية)', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: Builder(builder: (c) => orderPayBlock(_order(pickedUp: false))!)),
    ));
    await t.pump();
    expect(find.textContaining(kPayPickupDistance), findsOneWidget);
    expect(find.textContaining(kPayDeliveryDistance), findsOneWidget);
  });
}
