import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/theme.dart';
import 'package:courier/features/order/presentation/order_panel.dart';

import 'shots/fixtures.dart';

import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/shell/presentation/shell_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
    await loadFont('Roboto', 'assets/fonts/NotoSansArabic-Regular.ttf');
    await loadFont('sans', 'assets/fonts/NotoSansArabic-Regular.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
      if (icons.existsSync()) await loadFont('MaterialIcons', icons.path);
    }
  });

  // الشل بيتفتح بـme جاهزة (بدون سيرفر): أهم حاجة إن مفيش ProviderNotFound
  // ولا Overflow في الأب بار والتابات — دي كانت هتفشل في التشغيل بس مش في التحليل.
  testWidgets('home tab shows the open offer', (t) async {
    await pumpShell(t, shellMe(offer: sampleOffer()));
    expect(t.takeException(), isNull);
    expect(find.text(kHeadOffer), findsOneWidget);
    expect(find.text(kAccept), findsOneWidget);
    expect(find.text(kDecline), findsOneWidget);
  });

  testWidgets('home tab shows the current order full screen', (t) async {
    await pumpShell(t, shellMe(order: sampleOrder()));
    expect(t.takeException(), isNull);
    expect(find.byType(OrderPanel), findsOneWidget);
  });

  testWidgets('wallet tab shows the balance and the history', (t) async {
    await pumpShell(t, shellMe(order: sampleOrder()));
    await t.tap(find.text(kTabWallet));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.text(kHeadWallet), findsOneWidget);
    expect(find.text(kHeadHistory), findsOneWidget);
  });

  testWidgets('account tab shows the courier and logout', (t) async {
    await pumpShell(t, shellMe());
    await t.tap(find.text(kTabAccount));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.text(kLogout), findsOneWidget);
  });
}
