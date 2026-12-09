import 'package:flutter_test/flutter_test.dart';

import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api_error.dart';

/// سبب رفض الجلسة بيوصل في reason جانب UNAUTHENTICATED، والرسالة بتقول للمندوب يعمل إيه.
/// الرسالة العامة القديمة لازم تفضل زي ما هي لو السبب مش موجود.
void main() {
  test('كل سبب ليه رسالته', () {
    expect(errText(ApiError('UNAUTHENTICATED', reason: 'session_expired')),
        kSessionExpiredBody);
    expect(errText(ApiError('UNAUTHENTICATED', reason: 'code_rotated')),
        kSessionCodeRotated);
    expect(errText(ApiError('UNAUTHENTICATED', reason: 'courier_inactive')),
        kSessionCourierInactive);
    expect(errText(ApiError('UNAUTHENTICATED', reason: 'session_invalid')),
        kSessionInvalid);
  });

  test('من غير سبب أو بسبب غريب: الرسالة العامة زي الأول', () {
    expect(errText(ApiError('UNAUTHENTICATED')), 'الجلسة انتهت');
    expect(errText(ApiError('UNAUTHENTICATED', reason: 'something_new')),
        'الجلسة انتهت');
  });

  test('السبب مابيغيّرش رسالة باقي الأكواد', () {
    expect(errText(ApiError('INVALID_CODE')), 'الكود غلط');
    expect(errText(ApiError('CODE_EXPIRED')),
        'الكود انتهى، اعمل كود جديد من «نسيت الكود؟»');
    expect(errText(ApiError('COURIER_DEBT_LIMIT')), kDebtBlocked);
  });
}
