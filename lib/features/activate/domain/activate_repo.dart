import '../../../core/network/api.dart';

/// الواجهة اللي شاشة التفعيل بتتكلم بيها مع السيرفر.
abstract class ActivateRepo {
  /// كود تفعيل جديد على إيميل المندوب (لو الرقم مسجّل وعليه إيميل).
  Future<void> forgotCode(String phone);

  /// تفعيل الجهاز بكود الدعم. بيرجع توكن الجهاز.
  Future<String> activate(String phone, String code);
}

/// التنفيذ الحقيقي فوق [Api].
class ApiActivateRepo implements ActivateRepo {
  const ApiActivateRepo();

  @override
  Future<void> forgotCode(String phone) => Api.call('POST', 'courier/forgot-code', auth: false, body: {'phone': phone});

  @override
  Future<String> activate(String phone, String code) async {
    final j = await Api.call('POST', 'courier/activate', auth: false, body: {'phone': phone, 'code': code});
    return '${j['token']}';
  }
}
