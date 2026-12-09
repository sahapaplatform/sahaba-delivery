// الإذن المقفول نهائيًا (deniedForever): النظام مش هيعرض دايلوج الإذن تاني،
// فالبانر لازم يدي المندوب طريق يفتح إعدادات التطبيق بدل «حاول تاني» اللي
// عمره ما هينفع في الحالة دي.
import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/presentation/location_banner.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget host(Widget child) =>
    MaterialApp(theme: buildAppTheme(), home: Scaffold(body: child));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('البانر فيه «حاول تاني» بس لما الإذن مش مقفول نهائيًا', (t) async {
    await t.pumpWidget(host(LocationBanner(busy: false, onRetry: () {})));
    expect(find.text(kRetry), findsOneWidget);
    expect(find.text(kOpenSettings), findsNothing);
  });

  testWidgets('لما الإذن مقفول: «افتح الإعدادات» جنب «حاول تاني» وبينده', (
    t,
  ) async {
    var opened = 0;
    await t.pumpWidget(
      host(
        LocationBanner(
          busy: false,
          onRetry: () {},
          onOpenSettings: () => opened++,
        ),
      ),
    );
    expect(find.text(kRetry), findsOneWidget);
    expect(find.text(kOpenSettings), findsOneWidget);
    await t.tap(find.text(kOpenSettings));
    expect(opened, 1);
  });

  testWidgets('الزرارين بيتقفلوا وقت الانشغال', (t) async {
    await t.pumpWidget(
      host(
        LocationBanner(
          busy: true,
          onRetry: () {},
          onOpenSettings: () {},
        ),
      ),
    );
    final b = t.widget<TextButton>(
      find.widgetWithText(TextButton, kOpenSettings),
    );
    expect(b.onPressed, isNull);
  });

  testWidgets('البانر بزرارين مابيoverflowش على شاشة ضيقة (٣٢٠)', (t) async {
    await t.pumpWidget(
      host(
        SizedBox(
          width: 320,
          child: LocationBanner(
            busy: false,
            onRetry: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.text(kOpenSettings), findsOneWidget);
    expect(find.text(kRetry), findsOneWidget);
  });

  test('إذن مقفول نهائيًا: locDenied بيترفع والرسالة بتفضل زي ما هي', () async {
    final cubit = HomeCubit(
      preview: {
        'courier': {'id': 'c1', 'is_available': true},
      },
      sendLocationFn: () async => LocationSend.unavailable,
      permissionBlockedFn: () async => true,
    );
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isTrue);
    expect(cubit.state.locDenied, isTrue);
    expect(cubit.state.toast, kLocationStopped);
    await cubit.close();
  });

  test('الـGPS واقف بس الإذن مفتوح: مفيش زرار إعدادات', () async {
    final cubit = HomeCubit(
      preview: {
        'courier': {'id': 'c1', 'is_available': true},
      },
      sendLocationFn: () async => LocationSend.unavailable,
      permissionBlockedFn: () async => false,
    );
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isTrue);
    expect(cubit.state.locDenied, isFalse);
    await cubit.close();
  });

  test('النجاح بعد الإذن المقفول بيشيل العلمين', () async {
    var next = LocationSend.unavailable;
    var blocked = true;
    final cubit = HomeCubit(
      preview: {
        'courier': {'id': 'c1', 'is_available': true},
      },
      sendLocationFn: () async => next,
      permissionBlockedFn: () async => blocked,
    );
    await cubit.sendLocationNow();
    expect(cubit.state.locDenied, isTrue);

    next = LocationSend.sent;
    blocked = false;
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isFalse);
    expect(cubit.state.locDenied, isFalse);
    await cubit.close();
  });

  test('زرار الإعدادات بينده اللي اتحقن', () async {
    var opened = 0;
    final cubit = HomeCubit(
      preview: {
        'courier': {'id': 'c1', 'is_available': true},
      },
      openSettingsFn: () async {
        opened++;
        return true;
      },
    );
    await cubit.openLocationSettings();
    expect(opened, 1);
    await cubit.close();
  });
}
