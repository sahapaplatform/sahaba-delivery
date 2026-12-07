import '../core/network/api.dart';
import '../core/push/push_service.dart';

/// الواجهة اللي جذر التطبيق بيتكلم بيها مع الجلسة.
abstract class AppRepo {
  /// فيه جلسة محفوظة على الجهاز؟
  bool get signedIn;

  /// خروج: إلغاء تسجيل الإشعارات ثم مسح الجلسة.
  Future<void> logout();
}

/// التنفيذ الحقيقي فوق Api.
class ApiAppRepo implements AppRepo {
  const ApiAppRepo();

  @override
  bool get signedIn => Api.token != null;

  @override
  Future<void> logout() async {
    await unregisterPushToken();
    await Api.forceLogout();
  }
}
