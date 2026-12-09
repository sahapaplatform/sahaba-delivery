// العطل اللي بلّغ عنه المختبر: الشريط الأخضر «الطلب جاهز، اطلع استمله» مش زرار، وصناديق
// كود الاستلام كانت بتختفي لو السيرفر لسه مسجلش وصول المتجر — فالمندوب مكانش بيلاقي
// أي زرار استلام ولا رسالة تقول ليه.
import 'dart:io';

import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> order({
  String? arrivedStoreAt,
  String? pickupVerifiedAt,
  String? arrivedCustomerAt,
  Object? payStoreAmount = 100,
}) => {
  'id': 'ca7a52df-2c35-4490-afa1-0ff5d90ea061',
  'order_number': 334,
  'status': 'ready',
  'payment_method': 'cash',
  'total': 125.0,
  'pay_store_amount': payStoreAmount,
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
  'arrived_store_at': arrivedStoreAt,
  'pickup_verified_at': pickupVerifiedAt,
  'arrived_customer_at': arrivedCustomerAt,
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

Map<String, dynamic> me(Map<String, dynamic> o) => {
  'courier': {'name': 'أحمد', 'number': 12, 'is_available': true, 'location_ok': false},
  'balance': {'net': 0, 'debt_warning': false, 'debt_blocked': false},
  'location_seconds': 45,
  'support_whatsapp': '201000000000',
  'server_time': DateTime.now().toUtc().toIso8601String(),
  'order': o,
  'offer': null,
  'history': <Map<String, dynamic>>[],
};

class _FakeOrderRepo implements OrderRepo {
  final calls = <String>[];
  @override
  Future<Map<String, dynamic>> verify(String id, String purpose, String code,
      {double? lat, double? lng}) async {
    calls.add('verify:$purpose:$code');
    return {'ok': true, 'pay_store': 100, 'courier_fee': 47};
  }

  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async => {'ok': true};

  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) async {}

  @override
  Future<void> storeProblem(String id, String note) async {}
}

Future<void> pumpShell(WidgetTester t, Map<String, dynamic> o, {OrderRepo? repo}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(412, 915);
  t.view.devicePixelRatio = 1.0;
  await t.pumpWidget(
    BlocProvider(
      create: (_) => AppCubit(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ShellPage(previewMe: me(o), orderRepo: repo),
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

  testWidgets('وصلش المتجر: زرار الاستلام موجود ومعاه سبب واضح', (t) async {
    await pumpShell(t, order());
    expect(t.takeException(), isNull);
    expect(find.text(kPickedUpBtn), findsOneWidget);
    expect(find.text(kArrivalStoreHint), findsOneWidget);
    expect(find.text(kRefreshLocation), findsOneWidget);
  });

  testWidgets('الضغط على «استلمت الطلب» بينادي السيرفر بكود الاستلام', (t) async {
    final repo = _FakeOrderRepo();
    await pumpShell(t, order(), repo: repo);
    await t.tap(find.text(kPickedUpBtn));
    await t.pump();
    // النداء بيعدي على قراية الموقع (قناة بلوجن) قبل ما يوصل للسيرفر.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pump();
    expect(repo.calls, ['verify:pickup:']);
  });

  testWidgets('وصل المتجر: مفيش سطر تحذير', (t) async {
    await pumpShell(t, order(arrivedStoreAt: '2026-12-07T10:00:00Z'));
    expect(t.takeException(), isNull);
    expect(find.text(kPickedUpBtn), findsOneWidget);
    expect(find.text(kArrivalStoreHint), findsNothing);
  });

  testWidgets('معاه الطلب ووصلش العميل: زرار التسليم موجود ومعاه سبب', (t) async {
    await pumpShell(t, order(
      arrivedStoreAt: '2026-12-07T10:00:00Z',
      pickupVerifiedAt: '2026-12-07T10:05:00Z',
    ));
    expect(t.takeException(), isNull);
    expect(find.text(kDeliveredBtn), findsOneWidget);
    expect(find.text(kArrivalCustomerHint), findsOneWidget);
  });

  testWidgets('مبلغ التاجر مش معروف: الزرار مقفول وبيقول ليه', (t) async {
    await pumpShell(t, order(arrivedStoreAt: '2026-12-07T10:00:00Z', payStoreAmount: null));
    expect(t.takeException(), isNull);
    expect(find.text(kStoreAmountUnknownReason), findsOneWidget);
  });
}
