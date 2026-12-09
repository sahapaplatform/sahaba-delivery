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
    // السيرفر مش شايف خروج التطبيق: من غير النداء ده التوكن بيفضل صالح ٧ أيام
    // والتسجيل شغال، والمندوب يفضل «متاح» فياخد عروض مكانش هيرد عليها.
    // لو النداء فشل (شبكة/سيرفر) الخروج المحلي بيكمّل عادي.
    try {
      await Api.call('POST', 'courier/logout', body: {});
    } catch (_) {}
    await unregisterPushToken();
    await Api.forceLogout();
  }
}
