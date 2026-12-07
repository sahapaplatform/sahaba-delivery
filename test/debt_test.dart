// شريط المديونية: الحقلين جايين من السيرفر (debt_warning / debt_blocked)، والتطبيق
// بيرسمهم بس. مفيش أي حساب من net هنا.
import 'dart:io';

import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api_error.dart';
import 'package:courier/features/home/domain/courier_repo.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> meJson({bool warning = false, bool blocked = false, num net = 0}) => {
  'courier': {'name': 'أحمد', 'number': 12, 'is_available': true, 'location_ok': true},
  'balance': {'net': net, 'debt_warning': warning, 'debt_blocked': blocked},
  'location_seconds': 45,
  'support_whatsapp': '201000000000',
  'server_time': DateTime.now().toUtc().toIso8601String(),
  'order': null,
  'offer': null,
  'history': <Map<String, dynamic>>[],
};

Map<String, dynamic> offerJson() => {
  'id': '33333333-3333-3333-3333-333333333333',
  'order_number': 4244,
  'store_name': 'مطعم الشام',
  'delivery_distance_km': 4,
  'total': 90.0,
  'payment_method': 'cash',
  'offer_expires_at':
      DateTime.now().toUtc().add(const Duration(seconds: 55)).toIso8601String(),
};

Map<String, dynamic> orderJson() => {
  'id': '44444444-4444-4444-4444-444444444444',
  'order_number': 4245,
  'status': 'ready',
  'payment_method': 'cash',
  'total': 125.0,
  'pay_store_amount': 100,
  'collect_from_customer': 125,
  'store_name': 'مطعم الشام',
  'store_address': 'شارع 7، سموحة',
  'store_phone': '01000000000',
  'customer_name': 'أحمد',
  'customer_phone': '01100000000',
  'delivery_address': 'شارع 9، سيدي جابر',
  'items': [
    {'name': 'شاورما فراخ', 'qty': 2, 'price': 60},
  ],
  'courier_pay': {
    'parts': {'pickup_fee': 5, 'pickup_distance': 4, 'delivery_fee': 28, 'delivery_distance': 10},
    'km': {'pickup': 2, 'delivery': 5},
    'rates': {'pickup_fee': 5, 'per_km_pickup': 2, 'delivery_fee': 28, 'per_km_delivery': 2, 'currency': 'EGP'},
    'total': 47,
    'currency': 'EGP',
  },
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

class _DebtRepo implements CourierRepo {
  _DebtRepo(this.json);
  final Map<String, dynamic> json;

  @override
  Future<Map<String, dynamic>> me() async => json;

  @override
  Future<void> setAvailable(bool available) async {}

  @override
  Future<void> offerAction(String orderId, String action) async =>
      throw ApiError('COURIER_DEBT_LIMIT');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
      final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (icons.existsSync()) await loadFont('MaterialIcons', icons.path);
    }
    if (!roboto) await loadFont('Roboto', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  testWidgets('debt_warning: شريط أصفر والشغل مكمّل', (t) async {
    await pumpShell(t, meJson(warning: true, net: -320));
    expect(t.takeException(), isNull);
    expect(find.text(kDebtWarning), findsOneWidget);
    expect(find.text(kDebtBlocked), findsNothing);
    // لسه بيشوف «مفيش طلبات» عادي: التحذير مش بيمنع حاجة.
    expect(find.text(kNoOrdersNow), findsOneWidget);
  });

  testWidgets('debt_blocked: شريط أحمر ورسالة مفهومة بدل «مفيش طلبات»', (t) async {
    await pumpShell(t, meJson(warning: true, blocked: true, net: -520));
    expect(t.takeException(), isNull);
    expect(find.text(kDebtBlocked), findsOneWidget);
    expect(find.text(kDebtWarning), findsNothing);
    expect(find.text(kDebtBlockedEmpty), findsOneWidget);
    expect(find.text(kNoOrdersNow), findsNothing);
  });

  testWidgets('مفيش حساب من net: −٩٠٠ من غير الأعلام مفيش شريط', (t) async {
    await pumpShell(t, meJson(net: -900));
    expect(t.takeException(), isNull);
    expect(find.text(kDebtWarning), findsNothing);
    expect(find.text(kDebtBlocked), findsNothing);
    expect(find.text(kNoOrdersNow), findsOneWidget);
  });


  testWidgets('الشريط بيبان وهو معاه طلب (الطلب بيملأ الشاشة)', (t) async {
    await pumpShell(t, {
      ...meJson(warning: true, blocked: true, net: -520),
      'order': orderJson(),
    });
    expect(t.takeException(), isNull);
    expect(find.text(kDebtBlocked), findsOneWidget);
  });


  testWidgets('لو السيرفر حط الحقلين في الجذر بدل balance', (t) async {
    final me = meJson();
    me['debt_warning'] = true;
    me['debt_blocked'] = true;
    await pumpShell(t, me);
    expect(t.takeException(), isNull);
    expect(find.text(kDebtBlocked), findsOneWidget);
  });

  test('COURIER_DEBT_LIMIT بيطلع رسالة القفل نفسها', () {
    expect(errText(ApiError('COURIER_DEBT_LIMIT')), kDebtBlocked);
  });

}
