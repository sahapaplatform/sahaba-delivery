// مولّد لقطات الشل (مش اختبار CI): بيتشغّل بالإيد لما الشكل يتغيّر.
//   flutter test --update-goldens test/shots/shell_shots.dart
// اللقطات بتطلع في test/shots/out/ ومش بتتحفظ في الريبو.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/order/presentation/fail_reason_dialog.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';

import 'fixtures.dart';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> shot(
  WidgetTester t,
  String name,
  Map<String, dynamic> data, {
  String? tapTab,
}) async {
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
        home: ShellPage(previewMe: data),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 300));
  if (tapTab != null) {
    await t.tap(find.text(tapTab));
    await t.pump(const Duration(milliseconds: 300));
  }
  expect(t.takeException(), isNull);
  await expectLater(find.byType(ShellPage), matchesGoldenFile('out/$name.png'));
}

void main() {
  setUpAll(() async {
    await loadFont('sans', 'assets/fonts/NotoSansArabic-Regular.ttf');
    // خط احتياطي للرموز اللي خط العربي مفيهاش (# والأقواس) — من خطوط النظام.
    final latin = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
    if (latin.existsSync()) await loadFont('latin', latin.path);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
      if (icons.existsSync()) await loadFont('MaterialIcons', icons.path);
    }
  });

  testWidgets(
    'home with order',
    (t) => shot(t, 'shell_home_order', shellMe(order: sampleOrder())),
  );
  testWidgets(
    'home with offer',
    (t) => shot(t, 'shell_home_offer', shellMe(offer: sampleOffer())),
  );
  testWidgets('home empty', (t) => shot(t, 'shell_home_empty', shellMe()));
  testWidgets(
    'wallet',
    (t) => shot(
      t,
      'shell_wallet',
      shellMe(order: sampleOrder()),
      tapTab: kTabWallet,
    ),
  );
  testWidgets(
    'account',
    (t) => shot(t, 'shell_account', shellMe(), tapTab: kTabAccount),
  );

  testWidgets('fail reason dialog', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showFailReasonDialog(c),
                child: const Text(kFailReasonTitle),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text(kFailReasonTitle));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/shell_fail_reason.png'),
    );
  });
}
