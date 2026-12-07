// مولّد لقطات الشل (مش اختبار CI): بيتشغّل بالإيد لما الشكل يتغيّر.
//   flutter test --update-goldens test/shots/shell_shots.dart
// اللقطات بتطلع في test/shots/out/ ومش بتتحفظ في الريبو.
import 'dart:io';

import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/theme/app_text.dart';
import 'package:courier/features/activate/presentation/activate_page.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    await loadFont(kFontFamily, 'assets/fonts/NotoSansArabic-Regular.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final r = File('$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
      if (r.existsSync()) await loadFont('Roboto', r.path);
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
    'wallet',
    (t) => shot(t, 'shell_wallet', shellMe(order: sampleOrder()), tapTab: kTabWallet),
  );
  testWidgets(
    'account',
    (t) => shot(t, 'shell_account', shellMe(order: sampleOrder()), tapTab: kTabAccount),
  );

  testWidgets('debt warning bar', (t) async {
    final me = shellMe(order: sampleOrder());
    me['balance'] = {...(me['balance'] as Map), 'debt_warning': true, 'net': -320};
    await shot(t, 'shell_debt_warning', me);
  });
  testWidgets('debt blocked bar', (t) async {
    final me = shellMe();
    me['balance'] = {...(me['balance'] as Map), 'debt_warning': true, 'debt_blocked': true, 'net': -520};
    await shot(t, 'shell_debt_blocked', me);
  });
  testWidgets('order not arrived yet', (t) {
    final o = sampleOrder()..['arrived_store_at'] = null;
    return shot(t, 'shell_order_not_arrived', shellMe(order: o));
  });
  testWidgets('activate after the session ended', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ActivatePage(onActivated: () {}, notice: kSessionEnded),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/shell_activate_session_ended.png'),
    );
  });
}
