import '../../../core/network/api.dart';

/// صفحة من سجل الطلبات: الصفوف + مرشّح الصفحة اللي بعدها.
///
/// [nextBefore] فاضي = مفيش صفحة تانية. ده كمان الـfallback مع نسخة السيرفر القديمة
/// اللي مش بترجّع `next_before` أصلاً: بنعتبرها آخر صفحة ومفيش زر «عرض المزيد».
class HistoryPage {
  const HistoryPage(this.rows, {this.nextBefore, this.nextBeforeId});

  final List rows;
  final String? nextBefore;
  final String? nextBeforeId;

  bool get hasMore => nextBefore != null;
}

/// الواجهة اللي سجل الطلبات بيتكلم بيها مع السيرفر.
abstract class HistoryRepo {
  /// صفحة من آخر الطلبات المقفولة للمندوب.
  ///
  /// [before] و[beforeId] مرشّح آخر صف في الصفحة اللي قبلها (بيرجعهم السيرفر في
  /// `next_before` و`next_before_id`).
  Future<HistoryPage> orders({int limit, String? before, String? beforeId});
}

/// حجم الصفحة الافتراضي: ٢٠ صف بدل ٥٠، والرد بيقل معاه بحوالي ٦٠%.
const int kHistoryPageSize = 20;

/// التنفيذ الحقيقي فوق [Api].
class ApiHistoryRepo implements HistoryRepo {
  const ApiHistoryRepo();

  @override
  Future<HistoryPage> orders({
    int limit = kHistoryPageSize,
    String? before,
    String? beforeId,
  }) async {
    final q = StringBuffer('courier/history?limit=$limit');
    if (before != null && before.isNotEmpty) {
      q.write('&before=${Uri.encodeQueryComponent(before)}');
      if (beforeId != null && beforeId.isNotEmpty) {
        q.write('&before_id=$beforeId');
      }
    }
    final r = await Api.call('GET', q.toString());
    final m = r is Map ? r : const <String, dynamic>{};
    return HistoryPage(
      (m['orders'] as List?) ?? const [],
      nextBefore: m['next_before'] as String?,
      nextBeforeId: m['next_before_id'] as String?,
    );
  }
}
