// حارس على العطل التاني (صف ١٠٠): توكن ميت كان بيسيب الرئيسية على «بيحاول يتصل…»
// حوالي ١٦ ثانية، وبعدها يعرض «مفيش اتصال» بدل ما الجذر يروح لشاشة التفعيل.
import 'package:courier/core/network/api_error.dart';
import 'package:courier/features/home/domain/courier_repo.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _DeadSessionRepo implements CourierRepo {
  @override
  Future<Map<String, dynamic>> me() async => throw ApiError('UNAUTHENTICATED');

  @override
  Future<void> setAvailable(bool available) async {}

  @override
  Future<void> offerAction(String orderId, String action) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('جلسة ميتة: مفيش رسالة اتصال والتحميل بيقف', () async {
    final c = HomeCubit(repo: _DeadSessionRepo());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(c.state.loading, isFalse);
    expect(c.state.error, isNull,
        reason: 'الجذر هو اللي بيحوّل للتفعيل، مش رسالة شبكة');

    await c.close();
  });
}
