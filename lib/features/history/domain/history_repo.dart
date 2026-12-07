import '../../../core/network/api.dart';

/// الواجهة اللي سجل الطلبات بيتكلم بيها مع السيرفر.
abstract class HistoryRepo {
  /// آخر الطلبات المقفولة للمندوب.
  Future<List> orders();
}

/// التنفيذ الحقيقي فوق [Api].
class ApiHistoryRepo implements HistoryRepo {
  const ApiHistoryRepo();

  @override
  Future<List> orders() async {
    final r = await Api.call('GET', 'courier/history');
    return (r['orders'] as List?) ?? const [];
  }
}
