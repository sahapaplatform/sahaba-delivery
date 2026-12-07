import '../constants/api_errors.dart';
import '../constants/app_strings.dart';

/// خطأ الباك اند: كود بس، والنص العربي بيتحسب في [errText].
class ApiError implements Exception {
  final String code;
  ApiError(this.code);

  @override
  String toString() => code;
}

/// أي خطأ -> رسالة تتعرض للمندوب.
String errText(Object e) {
  if (e is ApiError) return apiErrorsAr[e.code] ?? kUnknownError;
  return kNoConnection;
}
