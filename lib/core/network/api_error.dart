import '../constants/api_errors.dart';
import '../constants/app_strings.dart';

/// خطأ الباك اند: كود بس، والنص العربي بيتحسب في [errText].
class ApiError implements Exception {
  final String code;

  /// سبب الرفض لو السيرفر بعته (مثال: session_expired · code_rotated). null = مش معروف.
  final String? reason;
  ApiError(this.code, {this.reason});

  @override
  String toString() => reason == null ? code : '$code/$reason';
}

/// أي خطأ -> رسالة تتعرض للمندوب.
String errText(Object e) {
  if (e is ApiError) {
    // سبب رفض الجلسة أدق من الرسالة العامة، ولو مش موجود بنرجع للعامة زي الأول.
    final byReason =
        e.code == 'UNAUTHENTICATED' ? sessionReasonAr[e.reason] : null;
    return byReason ?? apiErrorsAr[e.code] ?? kUnknownError;
  }
  return kNoConnection;
}
