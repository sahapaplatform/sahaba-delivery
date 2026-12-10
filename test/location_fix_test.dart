import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:courier/features/order/state/order_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// بند 9ace: كل نقطة موقع لازم تكون معاها دقة ووقت التقاط ومصدر، والنقطة
/// الضعيفة/القديمة/المستقبلية ماتتبعتش أصلاً بدل ما السيرفر يرفضها.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 12, 10, 3, 0, 0);

  test('نقطة صالحة: مفيش مشكلة', () {
    expect(
      fixProblem(
        accuracy: 12,
        capturedAt: now.subtract(const Duration(seconds: 5)),
        now: now,
      ),
      isNull,
    );
    // على الحد بالظبط (33 متر / 171 ثانية) النقطة بتعدي.
    expect(
      fixProblem(
        accuracy: kMaxFixAccuracyM,
        capturedAt: now.subtract(const Duration(seconds: kMaxFixAgeSeconds)),
        now: now,
      ),
      isNull,
    );
  });

  test('دقة أضعف من حد السيرفر: ماتتبعتش', () {
    expect(
      fixProblem(accuracy: kMaxFixAccuracyM + 1, capturedAt: now, now: now),
      'poor_accuracy',
    );
  });

  test('نقطة قديمة: ماتتبعتش', () {
    expect(
      fixProblem(
        accuracy: 10,
        capturedAt: now.subtract(
          const Duration(seconds: kMaxFixAgeSeconds + 1),
        ),
        now: now,
      ),
      'stale_fix',
    );
  });

  test('وقت من المستقبل: ماتتبعتش', () {
    expect(
      fixProblem(
        accuracy: 10,
        capturedAt: now.add(const Duration(minutes: 5)),
        now: now,
      ),
      'future_fix',
    );
    // فارق صغير (ساعة الجهاز بثانية زيادة) بيعدي.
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
