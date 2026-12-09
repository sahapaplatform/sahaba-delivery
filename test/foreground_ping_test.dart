// حراس على نبضة الموقع عند الفتح/الرجوع للمقدمة: التوزيع بيسأل على نقطة أحدث من
// ١٠ دقايق، فلازم المندوب المتاح يبعت موقعه فورًا مش بعد دورة الـ٥ دقايق.
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/domain/courier_repo.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> meOf({bool available = true, bool withOrder = false}) => {
  'courier': {
    'id': 'c1',
    'name': 'أحمد',
    'number': 12,
    'is_available': available,
  },
  'balance': {'net': 0, 'debt_warning': false, 'debt_blocked': false},
  'location_seconds': 45,
  'server_time': '2026-12-09T05:00:00Z',
  if (withOrder)
    'order': {
      'id': 'o1',
      'order_number': 395,
      'status': 'ready',
      'total': 100.0,
    },
};

class _Repo implements CourierRepo {
  _Repo(this.reply);
  final Map<String, dynamic> reply;

  @override
  Future<Map<String, dynamic>> me() async => reply;

  @override
  Future<void> setAvailable(bool available) async {}

  @override
  Future<void> offerAction(String orderId, String action) async {}
}

/// بيسيب الميكروتاسك والدورات اللى اتجدولت تخلص (الـboot والـload مابيرجعوش future).
Future<void> settle(bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // الـrealtime بيسأل الـsecure storage؛ في الاختبار بيرجع فاضي بدل ما يرمي.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null,
        );
  });

  test('فتح التطبيق وهو متاح: نبضة موقع فورًا', () async {
    var sent = 0;
    final cubit = HomeCubit(
      repo: _Repo(meOf()),
      sendLocationFn: () async {
        sent++;
        return LocationSend.sent;
      },
    );
    await settle(() => sent > 0);
    expect(sent, 1);
    await cubit.close();
  });

  test('الرجوع للمقدمة وهو متاح: نبضة موقع', () async {
    var sent = 0;
    final cubit = HomeCubit(
      preview: meOf(),
      repo: _Repo(meOf()),
      sendLocationFn: () async {
        sent++;
        return LocationSend.sent;
      },
    );
    expect(sent, 0);
    await cubit.onResumed();
    expect(sent, 1);
    await cubit.close();
  });

  test('مش متاح: مفيش نبضة عند الفتح', () async {
    var sent = 0;
    final cubit = HomeCubit(
      preview: meOf(available: false),
      repo: _Repo(meOf(available: false)),
      sendLocationFn: () async {
        sent++;
        return LocationSend.sent;
      },
    );
    await cubit.onResumed();
    expect(sent, 0);
    await cubit.close();
  });

  test('وهو معاه طلب: النبضة مش بتتكرر — دورة الموقع بتبعت لوحدها', () async {
    var sent = 0;
    final cubit = HomeCubit(
      preview: meOf(withOrder: true),
      repo: _Repo(meOf(withOrder: true)),
      sendLocationFn: () async {
        sent++;
        return LocationSend.sent;
      },
    );
    await cubit.onResumed();
    expect(sent, 1);
    await cubit.close();
  });
}
