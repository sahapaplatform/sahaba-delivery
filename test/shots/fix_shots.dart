// مولّد لقطات للإصلاحات الثلاثة (مش اختبار CI): بيتشغّل بالإيد.
//   flutter test --update-goldens test/shots/fix_shots.dart
import 'dart:async';
import 'dart:io';

import 'package:courier/app/theme.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/presentation/offer_card.dart';
import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/order/presentation/order_panel.dart';
import 'package:courier/features/wallet/presentation/balance_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// بيتشغّل بس لما SHOTS=1 يتحدد، عشان مايدخلش في CI.
void shot(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, body, skip: Platform.environment['SHOTS'] == null);
}

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

class _FakeRepo implements OrderRepo {
  @override
  Future<Map<String, dynamic>> verify(String id, String purpose, String code, {double? lat, double? lng}) async => {'ok': true};
  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async => {'ok': true};
  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) async {}
  @override
  Future<void> storeProblem(String id, String note) async {}
}

Map<String, dynamic> _order({Object? paidToStore = -95, String? arrivedCustomer}) => {
      'id': 'ca7a52df-2c35-4490-afa1-0ff5d90ea061',
      'order_number': 990107,
      'status': 'out_for_delivery',
      'payment_method': 'cash',
      'total': 157.8,
      'pay_store_amount': 95,
      'collect_from_customer': 157.8,
      'paid_to_store_amount': paidToStore,
      'store_refund_amount': 0,
      'store_name': '[TEST] مطعم تجريبي كامل - للمراجعة',
      'store_address': 'شارع التحرير، الإسكندرية (تجريبي)، سموحة',
      'store_phone': '01000000000',
      'store_lat': 31.2001,
      'store_lng': 29.9187,
      'customer_name': 'أحمد تيست ٢',
      'customer_phone': '01000000125',
      'delivery_address': 'شارع اختبار ١ - مبنى ٧',
      'delivery_lat': 31.2217,
      'delivery_lng': 29.9187,
      'arrived_store_at': '2026-12-07T23:44:39.000Z',
      'pickup_verified_at': '2026-12-07T23:44:52.000Z',
      'arrived_customer_at': arrivedCustomer,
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

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (c, k) => Directionality(textDirection: TextDirection.rtl, child: k!),
      home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(12), child: child)),
    );

void main() {
  setUpAll(() async {
    await loadFont('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final r = File('$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
      if (r.existsSync()) await loadFont('Roboto', r.path);
      final i = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (i.existsSync()) await loadFont('MaterialIcons', i.path);
    }
  });

  shot('offer with unknown delivery distance', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(412, 330);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(OfferCard(
      offer: {
        'order_number': 990107,
        'store_name': '[TEST] مطعم تجريبي كامل - للمراجعة',
        'store_address': 'شارع التحرير، الإسكندرية (تجريبي)، سموحة',
        'delivery_distance_km': null,
        'total': 157.8,
        'payment_method': 'cash',
        'offer_expires_at': DateTime.now().add(const Duration(seconds: 174)).toIso8601String(),
      },
      skew: Duration.zero,
      busy: false,
      onAction: (_) {},
    )));
    await t.pump(const Duration(milliseconds: 200));
    await expectLater(find.byType(OfferCard), matchesGoldenFile('out/fix_offer_distance_unknown.png'));
  });

  shot('paid to store absolute', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(412, 640);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(OrderPanel(
      order: _order(arrivedCustomer: '2026-12-07T23:47:27.000Z'),
      onChanged: () async {},
      repo: _FakeRepo(),
      sendLocationFn: () async => LocationSend.sent,
    )));
    await t.pump(const Duration(milliseconds: 200));
    await expectLater(find.byType(OrderPanel), matchesGoldenFile('out/fix_paid_to_store_abs.png'));
  });

  shot('refresh location while busy shows a toast', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(412, 640);
    t.view.devicePixelRatio = 1.0;
    final gate = Completer<LocationSend>();
    await t.pumpWidget(_wrap(OrderPanel(
      order: _order(),
      onChanged: () async {},
      repo: _FakeRepo(),
      sendLocationFn: () => gate.future,
    )));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('حدّث موقعي'));
    await t.pump();
    await t.tap(find.text('حدّث موقعي'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
    // ignore: avoid_print
    print('SNACK RECT: ' + t.getRect(find.text('بنبعت موقعك دلوقتي، استنى لحظة')).toString());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/fix_refresh_busy_toast.png'));
    gate.complete(LocationSend.sent);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  });

  shot('wallet pay parts sum to total', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 640));
    t.view.physicalSize = const Size(412, 640);
    t.view.devicePixelRatio = 1;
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
        debugShowCheckedModeBanner: false,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(12),
            child: BalanceBoxes(balance, parts: parts),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/fix_wallet_parts.png'),
    );
  });
}
