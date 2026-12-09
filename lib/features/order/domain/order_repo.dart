import '../../../core/network/api.dart';

/// الأسباب اللي دالة api بتقبلها في فشل الطلب (fail_reason.ts) — قايمة مغلقة،
/// أي قيمة برّاها بترجع 400. السبب الغلط بيحوّل التكلفة على سحابة، عشان كده
/// المندوب بيختار من القايمة دي بدل ما التطبيق يثبّت سبب واحد.
const failReasons = <String>[
  'customer_no_answer',
  'customer_refused',
  'wrong_address',
  'store_closed',
  'store_problem',
  'other',
];

/// الواجهة اللي بانل الطلب بيتكلم بيها مع السيرفر.
abstract class OrderRepo {
  /// تأكيد الكود: [purpose] = pickup أو delivery.
  Future<Map<String, dynamic>> verify(String id, String purpose, String code, {double? lat, double? lng});

  /// إرجاع الطلب للتاجر بعد فشله.
  Future<Map<String, dynamic>> returnOrder(String id, String code);

  /// طلب فشل للدعم بالسبب اللي المندوب اختاره ([reason] من [failReasons]).
  Future<void> fail(String id, String reason, {double? lat, double? lng});

  /// إبلاغ الدعم بمشكلة في الطلب.
  Future<void> storeProblem(String id, String note);
}

/// التنفيذ الحقيقي فوق [Api].
class ApiOrderRepo implements OrderRepo {
  const ApiOrderRepo();

  @override
  Future<Map<String, dynamic>> verify(String id, String purpose, String code, {double? lat, double? lng}) async =>
      Map<String, dynamic>.from(await Api.call('POST', 'courier/orders/$id/verify',
          body: {'purpose': purpose, 'code': code, 'lat': ?lat, 'lng': ?lng}) as Map);

  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) async =>
      Map<String, dynamic>.from(await Api.call('POST', 'courier/orders/$id/return', body: {'code': code}) as Map);

  @override
  Future<void> fail(String id, String reason, {double? lat, double? lng}) =>
      Api.call('POST', 'courier/orders/$id/fail', body: {'reason': reason, 'lat': lat, 'lng': lng});

  @override
  Future<void> storeProblem(String id, String note) =>
      Api.call('POST', 'courier/orders/$id/store-problem', body: {'note': note});
}
