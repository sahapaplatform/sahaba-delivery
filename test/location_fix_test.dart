import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:courier/features/order/state/order_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// بند 9ace: كل نقطة موقع معاها دقة ووقت التقاط ومصدر، والقراية اللي أضعف من
/// حدود السيرفر أو أقدم منها ماتتبعتش أصلاً، والحدود نفسها بتيجي من `/courier/me`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 12, 10, 3, 0, 0);

  setUp(resetLocationLimits);
  tearDown(resetLocationLimits);

  test('الافتراضي هو افتراضي السيرفر: 200 متر و600 ثانية', () {
    expect(locationLimits.maxAccuracyM, 200);
    expect(locationLimits.maxAgeSeconds, 600);
  });

  test('نقطة صالحة: مفيش مشكلة، والحد بالظبط بيعدي', () {
    expect(
      fixProblem(
        accuracy: 12,
        capturedAt: now.subtract(const Duration(seconds: 5)),
        now: now,
      ),
      isNull,
    );
    expect(
      fixProblem(
        accuracy: locationLimits.maxAccuracyM,
        capturedAt: now.subtract(
          Duration(seconds: locationLimits.maxAgeSeconds),
        ),
        now: now,
      ),
      isNull,
    );
  });

  test('دقة أضعف من حد السيرفر: ماتتبعتش', () {
    expect(
      fixProblem(accuracy: 201, capturedAt: now, now: now),
      'poor_accuracy',
    );
  });

  test('نقطة أقدم من الحد: ماتتبعتش', () {
    expect(
      fixProblem(
        accuracy: 10,
        capturedAt: now.subtract(const Duration(seconds: 601)),
        now: now,
      ),
      'stale_fix',
    );
  });

  test('وقت من المستقبل بفارق كبير: ماتتبعتش', () {
    expect(
      fixProblem(
        accuracy: 10,
        capturedAt: now.add(const Duration(minutes: 5)),
        now: now,
      ),
      'future_fix',
    );
    expect(
      fixProblem(
        accuracy: 10,
        capturedAt: now.add(const Duration(seconds: 30)),
        now: now,
      ),
      isNull,
    );
  });

  test('من غير دقة: ماتتبعتش', () {
    expect(
      fixProblem(accuracy: null, capturedAt: now, now: now),
      'no_accuracy',
    );
  });

  test('الحدود بتتقرا من رد /courier/me', () {
    applyLocationLimits({
      'location_max_accuracy_m': 33,
      'location_max_age_s': 171,
    });
    expect(locationLimits.maxAccuracyM, 33);
    expect(locationLimits.maxAgeSeconds, 171);
    // 40 متر: كان بيعدي على الافتراضي، ودلوقتي لا.
    expect(
      fixProblem(accuracy: 40, capturedAt: now, now: now),
      'poor_accuracy',
    );
    expect(
      fixProblem(
        accuracy: 10,
        capturedAt: now.subtract(const Duration(seconds: 200)),
        now: now,
      ),
      'stale_fix',
    );
    // على الحد بالظبط بيعدي.
    expect(
      fixProblem(
        accuracy: 33,
        capturedAt: now.subtract(const Duration(seconds: 171)),
        now: now,
      ),
      isNull,
    );
  });

  test('رد /me من غير الحدين مابيغيّرش الشغال، والخروج بيرجّع الافتراضي', () {
    applyLocationLimits({'location_max_accuracy_m': 50});
    expect(locationLimits.maxAccuracyM, 50);
    expect(locationLimits.maxAgeSeconds, 600);
    applyLocationLimits({
      'courier': {'id': 'c1'},
    });
    expect(locationLimits.maxAccuracyM, 50);
    applyLocationLimits(null);
    applyLocationLimits('nope');
    expect(locationLimits.maxAccuracyM, 50);
    resetLocationLimits();
    expect(locationLimits.maxAccuracyM, 200);
    expect(locationLimits.maxAgeSeconds, 600);
  });

  test('جسم النقطة: المكان + وقت الجهاز UTC + المصدر + الدقة', () {
    final body = locationPayload(
      lat: 31.2,
      lng: 29.9,
      accuracy: 8,
      capturedAt: DateTime.utc(2026, 12, 10, 2, 59, 30),
      source: 'gps',
    );
    expect(body['lat'], 31.2);
    expect(body['lng'], 29.9);
    expect(body['accuracy'], 8);
    expect(body['captured_at'], '2026-12-10T02:59:30.000Z');
    expect(body['source'], 'gps');
  });

  test('الرفض في جسم الرد (HTTP 200) بيتقري رفض مع السبب', () {
    expect(
      locationResultFrom({
        'ok': false,
        'error': 'LOCATION_REJECTED',
        'reason': 'WEAK_ACCURACY',
      }),
      LocationSend.rejected,
    );
    expect(
      locationResultFrom({
        'ok': false,
        'error': 'LOCATION_REJECTED',
        'reason': 'STALE_FIX',
      }),
      LocationSend.rejected,
    );
  });

  test('القراية الضعيفة بتوصل للمندوب كرسالة، ومفيش إعادة محاولة', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = OrderCubit(
      order: {'id': 'o1', 'status': 'ready'},
      sendLocationFn: () async => LocationSend.skipped,
    );
    await cubit.refreshLocation();
    expect(cubit.state.message, kLocationWeak);
    expect(cubit.state.busy, isFalse);
    await cubit.close();
  });

  test('دورة الموقع: القراية الضعيفة تحذير وتوست', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = HomeCubit(
      preview: {'id': 'c1'},
      sendLocationFn: () async => LocationSend.skipped,
    );
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isTrue);
    expect(cubit.state.toast, kLocationWeak);
    await cubit.close();
  });
}
