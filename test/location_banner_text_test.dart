import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/home/presentation/location_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// الشريط بيقول السبب الصح: إذن مقفول ≠ إشارة ضعيفة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget host(Widget child) => MaterialApp(
    theme: buildAppTheme(),
    home: Scaffold(body: child),
  );

  testWidgets('الإذن مقفول: النص بيتكلم عن الإذن', (t) async {
    await t.pumpWidget(
      host(
        LocationBanner(busy: false, permissionBlocked: true, onRetry: () {}),
      ),
    );
    expect(find.text(kLocationBanner), findsOneWidget);
    expect(find.text(kLocationWeakBanner), findsNothing);
  });

  testWidgets('إشارة ضعيفة: النص مابيقولش «فعّل الإذن»', (t) async {
    await t.pumpWidget(host(LocationBanner(busy: false, onRetry: () {})));
    expect(find.text(kLocationWeakBanner), findsOneWidget);
    expect(find.text(kLocationBanner), findsNothing);
  });
}
