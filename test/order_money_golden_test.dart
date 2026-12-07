import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/features/order/presentation/order_panel.dart';

Map<String, dynamic> base({
  String pm = 'cash',
  bool partner = false,
  bool pickedUp = false,
  bool atCustomer = false,
  bool atStore = true,
  Map<String, dynamic>? pay,
  num payStore = 100,
  num collect = 125,
}) =>
    {
      'id': '11111111-1111-1111-1111-111111111111',
      'order_number': 4242,
      'status': pickedUp ? 'out_for_delivery' : 'ready',
      'payment_method': pm,
      'is_partner': partner,
      'total': 125.00,
      'delivery_fee': 20.00,
      'service_fee': 5.00,
      'pay_store_amount': payStore,
      'collect_from_customer': collect,
      'paid_to_store_amount': pickedUp && pm == 'cash' && !partner ? -100 : 0,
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
      'arrived_store_at': atStore ? '2026-12-07T15:00:00Z' : null,
      'pickup_verified_at': pickedUp ? '2026-12-07T15:05:00Z' : null,
      'arrived_customer_at': atCustomer ? '2026-12-07T15:20:00Z' : null,
      'courier_pay': pay,
      'items': [
        {'name': 'شاورما', 'qty': 2, 'variant': 'كبير', 'notes': ''},
        {'name': 'بيبسي', 'qty': 1, 'variant': '', 'notes': 'بارد'},
      ],
    };

Map<String, dynamic> payObj() => {
      'parts': {'pickup_fee': 5, 'pickup_distance': 4, 'delivery_fee': 28, 'delivery_distance': 10, 'return_distance': 0},
      'km': {'pickup': 2, 'delivery': 5},
      'rates': {'pickup_fee': 5, 'per_km_pickup': 2, 'delivery_fee': 28, 'per_km_delivery': 2, 'currency': 'EGP'},
      'total': 47,
      'currency': 'EGP',
      'governorate': '3',
    };

Future<void> shot(WidgetTester t, String name, Map<String, dynamic> o) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(360, 720);
  t.view.devicePixelRatio = 1.0;
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    // الثيم مهم هنا: من غيره الجولدن بيتطلع مربعات بدل نص (الخط مش متحدد).
    theme: buildAppTheme(),
    home: Scaffold(body: SingleChildScrollView(child: OrderPanel(order: o, onChanged: () async {}))),
  ));
  await t.pump(const Duration(milliseconds: 300));
  await expectLater(find.byType(OrderPanel), matchesGoldenFile('goldens/$name.png'));
}

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> loadFonts() async {
  // الخط العربي المضمّن في الريبو، بنفس الاسم اللي في pubspec: من غيره النص بيطلع مربعات.
  await loadFont('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
  await loadFont('sans', 'assets/fonts/NotoSansArabic-Regular.ttf');
  final root = Platform.environment['FLUTTER_ROOT'];
  // Roboto الحقيقي للرموز اللي خط العربي مفيهاش (# والأقواس و/): لو حمّلنا الخط العربي
  // مكانه، الرموز دي تفضل مربعات في الجولدنز.
  var roboto = false;
  if (root != null) {
    final f = File('$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
    if (f.existsSync()) {
      await loadFont('Roboto', f.path);
      roboto = true;
    }
    final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await loadFont('MaterialIcons', icons.path);
  }
  if (!roboto) await loadFont('Roboto', 'assets/fonts/NotoSansArabic-Regular.ttf');
}

Future<void> shotFill(WidgetTester t, String name, Map<String, dynamic> o) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(360, 720);
  t.view.devicePixelRatio = 1.0;
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    // الثيم مهم هنا: من غيره الجولدن بيتطلع مربعات بدل نص (الخط مش متحدد).
    theme: buildAppTheme(),
    home: Scaffold(body: SizedBox(height: 640, child: OrderPanel(order: o, onChanged: () async {}))),
  ));
  await t.pump(const Duration(milliseconds: 300));
  await expectLater(find.byType(OrderPanel), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(loadFonts);
  testWidgets('cash non-partner at store', (t) async {
    await shot(t, 'cash_np_store', base(pay: payObj()));
  });
  testWidgets('cash non-partner at customer', (t) async {
    await shot(t, 'cash_np_customer', base(pickedUp: true, atCustomer: true, pay: payObj()));
  });
  testWidgets('card non-partner at customer', (t) async {
    await shot(t, 'card_np_customer', base(pm: 'card', pickedUp: true, atCustomer: true, pay: payObj(), payStore: 0, collect: 0));
  });
  testWidgets('cash partner at store', (t) async {
    await shot(t, 'cash_partner_store', base(partner: true, pay: payObj(), payStore: 0));
  });
  testWidgets('fill mode: cash non-partner at customer (fixed 640 height)', (t) async {
    await shotFill(t, 'fill_cash_np_customer', base(pickedUp: true, atCustomer: true, pay: payObj()));
  });
  testWidgets('cash non-partner, store amount missing', (t) async {
    final o = base(pay: payObj());
    o['pay_store_amount'] = null;
    await shot(t, 'cash_store_unknown', o);
  });
}
