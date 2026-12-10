import 'app_strings.dart';

/// كود الخطأ اللي بيرجعه الباك اند -> رسالة عربي يفهمها المندوب ويعرف يعمل إيه.
const apiErrorsAr = {
  'INVALID_CODE': 'الكود غلط',
  // الكود انتهت مدته (سيرفر: CODE_EXPIRED). الكود نفسه مش غلط — محتاج كود جديد.
  'CODE_EXPIRED': 'الكود انتهى، اعمل كود جديد من «نسيت الكود؟»',
  // السيرفر رفض طلب الفشل من غير سبب مقبول (نسخة قديمة أو سبب مش في القايمة).
  'FAIL_REASON_REQUIRED': 'اختار سبب الفشل الأول',
  'INVALID_REQUEST': 'الطلب ده مش متاح دلوقتي',
  'INVALID_STATUS_TRANSITION': 'حالة الطلب اتغيرت، حدّث الشاشة',
  'FINISH_ORDER_FIRST': 'خلّص طلبك الحالي الأول',
  'NOT_ARRIVED':
      'لسه مسجلناش وصولك للمكان — فعّل الموقع واضغط «حدّث موقعي» وجرّب تاني',
  'NOT_ASSIGNED': 'الطلب اتشال منك، مش هتقدر تسجّل وصول',
  'ADDRESS_LOCKED': 'العنوان مقفول',
  'TOO_MANY_ATTEMPTS': 'محاولات كتير، كلّم الدعم',
  'RATE_LIMITED': 'استنى شوية وجرّب تاني',
  'UNAUTHENTICATED': 'الجلسة انتهت',
  // السيرفر رفض قبول الطلب لأن رصيد المندوب تحت −٥٠٠. الجلسة سليمة.
  'COURIER_DEBT_LIMIT': kDebtBlocked,
};

/// reason (من السيرفر) -> رسالة. الكود بيفضل UNAUTHENTICATED زي ما هو.
const sessionReasonAr = {
  'session_expired': kSessionExpiredBody,
  'code_rotated': kSessionCodeRotated,
  'courier_inactive': kSessionCourierInactive,
  'session_invalid': kSessionInvalid,
  // جهاز واحد للمندوب (صف 64e38842): الدخول من جهاز تاني بيقفل الجلسة دي.
  'session_replaced': kSessionReplaced,
};
