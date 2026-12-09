// قرار 2026-12-08 (private.courier_verify في sahaba-db): كود الاستلام أو التسليم
// المطابق هو الإثبات، والموقع إشارة للمشرف مش شرط — السيرفر بيرجع ok:true و
// without_gps:true وبيكتب audit pickup_without_gps.
//
// المشكلة اللي هنا: الواجهة مكانتش بتمنع الإرسال، بس كانت بتستنى قراية GPS كاملة
// (١٥ ثانية دقة عالية + ٢٠ متوسطة) قبل ما تبعت، فالمندوب يشوف زرار ميت وتطلع
// توست «الموقع واقف» من نبضة الموقع الدورية في نفس الوقت.
import 'dart:async';

import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/order/state/order_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repo implements OrderRepo {
  final calls = <String>[];
  double? lastLat;
  double? lastLng;

  @override
  Future<Map<String, dynamic>> verify(
    String id,
    String purpose,
    String code, {
    double? lat,
    double? lng,
  }) async {
    calls.add('verify:$purpose:$code');
    lastLat = lat;
    lastLng = lng;
    return {'ok': true, 'purpose': purpose, 'pay_store': 0};
  }

  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async =>
      {'ok': true};

  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) async {
    calls.add('fail:$reason');
    lastLat = lat;
    lastLng = lng;
  }

  @override
  Future<void> storeProblem(String id, String note) async {}
}

Map<String, dynamic> order() => {
  'id': '11111111-1111-1111-1111-111111111111',
  'order_number': 4242,
  'status': 'ready',
  'payment_method': 'cash',
};

Position pos(double lat, double lng) => Position(
  latitude: lat,
  longitude: lng,
  timestamp: DateTime.utc(2026, 12, 9),
  accuracy: 8,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('مفيش موقع خالص: الكود بيتبعت برضه، وبمن غير lat/lng', () async {
    final repo = _Repo();
    final cubit = OrderCubit(
      order: order(),
      repo: repo,
      positionFn: () async => null,
    );
    final ok = await cubit.verify('pickup', '1234');
    expect(ok, isTrue);
    expect(repo.calls, ['verify:pickup:1234']);
    expect(repo.lastLat, isNull);
    expect(repo.lastLng, isNull);
    expect(cubit.state.message, isNull);
    await cubit.close();
  });

  test('الـGPS معلّق: مابنستناهوش، البعت بيحصل في أقل من ثانية', () async {
    final repo = _Repo();
    final cubit = OrderCubit(
      order: order(),
      repo: repo,
      positionFn: () => Completer<Position?>().future, // عمرها ما بترجع
      positionTimeout: const Duration(milliseconds: 50),
    );
    final sw = Stopwatch()..start();
    final ok = await cubit.verify('pickup', '9999');
    sw.stop();
    expect(ok, isTrue);
    expect(repo.calls, ['verify:pickup:9999']);
    expect(repo.lastLat, isNull);
    expect(sw.elapsedMilliseconds, lessThan(1000));
    await cubit.close();
  });

  test('قراية الموقع بترمي: بنبعت من غير موقع', () async {
    final repo = _Repo();
    final cubit = OrderCubit(
      order: order(),
      repo: repo,
      positionFn: () async => throw StateError('no gps'),
    );
    await cubit.verify('delivery', '4321');
    expect(repo.calls, ['verify:delivery:4321']);
    expect(repo.lastLat, isNull);
    await cubit.close();
  });

  test('الموقع موجود: بيوصل للسيرفر مع الكود', () async {
    final repo = _Repo();
    final cubit = OrderCubit(
      order: order(),
      repo: repo,
      positionFn: () async => pos(31.2001, 29.9187),
    );
    await cubit.verify('pickup', '1234');
    expect(repo.lastLat, 31.2001);
    expect(repo.lastLng, 29.9187);
    await cubit.close();
  });

  test('زر الفشل كمان مابيستناش الـGPS', () async {
    final repo = _Repo();
    final cubit = OrderCubit(
      order: order(),
      repo: repo,
      positionFn: () => Completer<Position?>().future,
      positionTimeout: const Duration(milliseconds: 50),
    );
    await cubit.fail('customer_no_answer');
    expect(repo.calls, ['fail:customer_no_answer']);
    expect(repo.lastLat, isNull);
    await cubit.close();
  });
}
