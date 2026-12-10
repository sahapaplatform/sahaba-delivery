// جهاز واحد للمندوب (صف 64e38842): الدخول من جهاز تاني بيقفل الجلسة القديمة،
// والجهاز القديم لازم يعرض السبب الصح بدل «الجلسة انتهت» العامة.
import 'package:courier/core/constants/api_errors.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('سبب session_replaced له رسالة عربية بتقول إن جهاز تاني فتح الحساب', () {
    expect(sessionReasonAr['session_replaced'], kSessionReplaced);
    expect(kSessionReplaced.contains('جهاز تاني'), isTrue);
  });

  test('الخطأ بيوصل للتطبيق برسالة السبب مش الرسالة العامة', () {
    final e = ApiError('UNAUTHENTICATED', reason: 'session_replaced');
    expect(errText(e), kSessionReplaced);
    expect(errText(e), isNot(kSessionEnded));
  });

  test('السبب المجهول لسه بيرجع الرسالة العامة', () {
    final e = ApiError('UNAUTHENTICATED', reason: 'something_else');
    expect(errText(e), apiErrorsAr['UNAUTHENTICATED']);
  });
}
