import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/features/order/presentation/order_panel.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Map<String, dynamic> order() => {
  'id': '11111111-1111-1111-1111-111111111111',
  'order_number': 4242,
  'status': 'ready',
  'payment_method': 'cash',
  'total': 125.0,
  'pay_store_amount': 100,
  'collect_from_customer': 125,
  'paid_to_store_amount': 0,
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
  'arrived_store_at': '2026-12-07T10:00:00Z',
  'items': [
    {'name': 'شاورما فراخ', 'qty': 2, 'price': 60},
    {'name': 'بيبسي', 'qty': 1, 'price': 5},
  ],
  'courier_pay': {
    'parts': {
      'pickup_fee': 5,
      'pickup_distance': 4,
      'delivery_fee': 28,
      'delivery_distance': 10,
    },
    'km': {'pickup': 2, 'delivery': 5},
    'rates': {
      'pickup_fee': 5,
      'per_km_pickup': 2,
      'delivery_fee': 28,
      'per_km_delivery': 2,
      'currency': 'EGP',
    },
    'total': 47,
    'currency': 'EGP',
  },
};

Map<String, dynamic> offer() => {
  'id': '22222222-2222-2222-2222-222222222222',
  'order_number': 4243,
  'store_name': 'مطعم الشام',
  'store_address': 'شارع 7، سموحة',
  'delivery_distance_km': 5,
  'total': 125.0,
  'payment_method': 'cash',
  'offer_expires_at': DateTime.now()
      .toUtc()
      .add(const Duration(seconds: 55))
      .toIso8601String(),
};

Map<String, dynamic> me({Map<String, dynamic>? o, Map<String, dynamic>? of}) =>
    {
      'courier': {
        'name': 'أحمد',
        'number': 12,
        'is_available': true,
        'location_ok': true,
      },
      'balance': {
        'order_money': 420,
        'sahaba_fee': 30,
        'courier_pay': 47,
        'net': -50,
      },
      'pay_parts_recent': {
        'n': 5,
        'pickup_distance': 4,
        'pickup_fee': 5,
        'delivery_distance': 10,
        'delivery_fee': 28,
        'total': 47,
      },
      'location_seconds': 45,
      'support_whatsapp': '201000000000',
      'server_time': DateTime.now().toUtc().toIso8601String(),
      'order': o,
      'offer': of,
      'history': [
        {
          'order_number': 4200,
          'store_name': 'مطعم الشام',
          'courier_fee': 47,
          'status': 'delivered',
          'payment_method': 'cash',
          'closed_at': '2026-12-06T18:20:00Z',
          'courier_pay': {'kind': 'delivered'},
        },
        {
          'order_number': 4198,
          'store_name': 'كافيه النيل',
          'courier_fee': 22,
          'status': 'cancelled',
          'payment_method': 'card',
          'closed_at': '2026-12-05T12:10:00Z',
          'courier_pay': {'kind': 'failed_before_pickup'},
        },
      ],
    };

Future<void> pumpShell(WidgetTester t, Map<String, dynamic> me) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(360, 720);
  t.view.devicePixelRatio = 1.0;
  await t.pumpWidget(
    BlocProvider(
      create: (_) => AppCubit(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ShellPage(previewMe: me),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  // نفس خط الجولدنز: من غير ما يتحمّل، النص بيترسم مربعات وبيطلّع Overflow وهمي.
  setUpAll(() async {
    await loadFont('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    await loadFont('sans', 'assets/fonts/NotoSansArabic-Regular.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    var roboto = false;
    if (root != null) {
      final r = File('$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
      if (r.existsSync()) {
        await loadFont('Roboto', r.path);
        roboto = true;
      }
      final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
      if (icons.existsSync()) await loadFont('MaterialIcons', icons.path);
    }
    if (!roboto) await loadFont('Roboto', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  // الشل بيتفتح بـme جاهزة (بدون سيرفر): أهم حاجة إن مفيش ProviderNotFound
  // ولا Overflow في الأب بار والتابات — دي كانت هتفشل في التشغيل بس مش في التحليل.
  testWidgets('home tab shows the open offer', (t) async {
    await pumpShell(t, me(of: offer()));
    expect(t.takeException(), isNull);
    expect(find.text(kHeadOffer), findsOneWidget);
    expect(find.text(kAccept), findsOneWidget);
    expect(find.text(kDecline), findsOneWidget);
  });

  testWidgets('home tab shows the current order full screen', (t) async {
    await pumpShell(t, me(o: order()));
    expect(t.takeException(), isNull);
    expect(find.byType(OrderPanel), findsOneWidget);
  });

  testWidgets('wallet tab shows the balance and the history', (t) async {
    await pumpShell(t, me(o: order()));
    await t.tap(find.text(kTabWallet));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.text(kHeadWallet), findsOneWidget);
    expect(find.text(kHeadHistory), findsOneWidget);
  });

  testWidgets('account tab shows the courier and logout', (t) async {
    await pumpShell(t, me());
    await t.tap(find.text(kTabAccount));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.text(kLogout), findsOneWidget);
  });
}
