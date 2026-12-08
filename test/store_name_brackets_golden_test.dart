// لقطة حراسة: اسم متجر فيه «[TEST]» لازم يظهر بأقواس مربعة سليمة، بالأساس
// اللي التطبيق بيشحنه فعلًا (assets/fonts) مش خط الـSDK.
import 'dart:io';

import 'package:courier/app/theme.dart';
import 'package:courier/features/order/presentation/order_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> order(String storeName) => {
  'id': '11111111-1111-1111-1111-111111111111',
  'order_number': 4242,
  'status': 'ready',
  'payment_method': 'cash',
  'total': 125.0,
  'pay_store_amount': 100,
  'collect_from_customer': 125,
  'paid_to_store_amount': 0,
  'store_refund_amount': 0,
  'store_name': storeName,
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
  'items': [
    {'name': 'شاورما', 'qty': 2, 'variant': 'كبير', 'notes': ''},
  ],
};

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await loadFont('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    await loadFont('Roboto', 'assets/fonts/Roboto-Regular.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (icons.existsSync()) await loadFont('MaterialIcons', icons.path);
    }
  });

  testWidgets('اسم متجر فيه [TEST] بيتعرض بأقواس سليمة', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1.0;
    final o = order('[TEST] مطعم الشام');
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrderPanel(order: o, onChanged: () async {}),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('[TEST]'), findsWidgets);
    await expectLater(
      find.byType(OrderPanel),
      matchesGoldenFile('goldens/store_name_brackets.png'),
    );
  });
}
