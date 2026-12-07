import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:courier/features/order/state/order_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// السيرفر بيرد 200 وبيرفض النقطة في الجسم (`ok: false`). الرفض ده مش نجاح:
/// المندوب لازم يشوف رسالة، والتطبيق يعيد المحاولة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('الرفض في جسم الرد بيتقري رفض مش نجاح', () {
    expect(
      locationResultFrom({
        'ok': false,
        'error': 'LOCATION_REJECTED',
        'reason': 'IMPLAUSIBLE_SPEED',
      }),
      LocationSend.rejected,
    );
    expect(locationResultFrom({'ok': true}), LocationSend.sent);
    expect(locationResultFrom({}), LocationSend.sent);
    expect(locationResultFrom(null), LocationSend.sent);
    expect(LocationSend.rejected.ok, isFalse);
    expect(LocationSend.sent.ok, isTrue);
  });

  test('رفض الموقع بيوصل للمندوب كرسالة، والنجاح بيشيلها', () async {
    SharedPreferences.setMockInitialValues({});
    var next = LocationSend.rejected;
    final cubit = OrderCubit(
      order: {'id': 'o1', 'status': 'ready'},
      sendLocationFn: () async => next,
    );
    await cubit.refreshLocation();
    expect(cubit.state.message, kLocationRejected);
    expect(cubit.state.busy, isFalse);

    next = LocationSend.sent;
    await cubit.refreshLocation();
    expect(cubit.state.message, isNull);

    await cubit.close();
  });

  test('مفيش قراية GPS: رسالة تانية غير رسالة الرفض', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = OrderCubit(
      order: {'id': 'o2', 'status': 'ready'},
      sendLocationFn: () async => LocationSend.unavailable,
    );
    await cubit.refreshLocation();
    expect(cubit.state.message, kLocationNeededForArrival);
    await cubit.close();
  });

  test('دورة الموقع: مفيش قراية GPS بتطلع تحذير وتوست مش تسكيت', () async {
    SharedPreferences.setMockInitialValues({});
    final cubit = HomeCubit(
      preview: {'id': 'c1'},
      sendLocationFn: () async => LocationSend.unavailable,
    );
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isTrue);
    expect(cubit.state.toast, kLocationStopped);
    await cubit.close();
  });

  test('دورة الموقع: النجاح بيشيل التحذير', () async {
    SharedPreferences.setMockInitialValues({});
    var next = LocationSend.unavailable;
    final cubit = HomeCubit(
      preview: {'id': 'c1'},
      sendLocationFn: () async => next,
    );
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isTrue);
    next = LocationSend.sent;
    await cubit.sendLocationNow();
    expect(cubit.state.locWarn, isFalse);
    await cubit.close();
  });
}
