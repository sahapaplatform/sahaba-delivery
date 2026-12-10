import '../../../core/location/location_service.dart';
import '../../../core/network/api.dart';

/// الواجهة اللي الرئيسية بتتكلم بيها مع السيرفر.
abstract class CourierRepo {
  /// حالة المندوب: العرض المفتوح، الطلب الحالي، الرصيد، وإعدادات الموقع.
  Future<Map<String, dynamic>> me();

  /// تشغيل/إيقاف الاستلام.
  Future<void> setAvailable(bool available);

  /// قبول أو رفض عرض طلب.
  Future<void> offerAction(String orderId, String action);
}

/// التنفيذ الحقيقي فوق [Api].
class ApiCourierRepo implements CourierRepo {
  const ApiCourierRepo();

  @override
  Future<Map<String, dynamic>> me() async {
    final me = Map<String, dynamic>.from(
      await Api.call('GET', 'courier/me') as Map,
    );
    // حدود الموقع بتيجي من نفس الرد، فكل فتحة/تحديث بيحدّثها معاها.
    applyLocationLimits(me);
    return me;
  }

  @override
  Future<void> setAvailable(bool available) =>
      Api.call('POST', 'courier/available', body: {'available': available});

  @override
  Future<void> offerAction(String orderId, String action) =>
      Api.call('POST', 'courier/orders/$orderId/$action', body: {});
}
