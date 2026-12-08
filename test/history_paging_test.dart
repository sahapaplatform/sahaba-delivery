// صفحات سجل الطلبات: limit + المرشّح (before, before_id) اللي بيرجعه السيرفر.
//
// السيرفر بيرجّع مع كل صفحة `next_before` + `next_before_id` (آخر صف في الصفحة). التطبيق
// بيبعتهم زي ما هما للصفحة اللي بعدها، ولو مش موجودين (نسخة سيرفر قديمة) بيعتبر إن مفيش
// صفحة تانية ومبيظهرش زر «عرض المزيد».
import 'package:flutter_test/flutter_test.dart';

import 'package:courier/features/history/domain/history_repo.dart';
import 'package:courier/features/history/state/history_cubit.dart';

Map<String, dynamic> _row(String id, String closedAt) => <String, dynamic>{
      'id': id,
      'order_number': '10$id',
      'status': 'delivered',
      'closed_at': closedAt,
      'courier_fee': '20.00',
    };

class _Repo implements HistoryRepo {
  _Repo(this.pages);

  final List<HistoryPage> pages;
  final calls = <Map<String, dynamic>>[];
  int _i = 0;

  @override
  Future<HistoryPage> orders({
    int limit = kHistoryPageSize,
    String? before,
    String? beforeId,
  }) async {
    calls.add({'limit': limit, 'before': before, 'before_id': beforeId});
    final p = _i < pages.length ? pages[_i] : const HistoryPage(<dynamic>[]);
    _i++;
    return p;
  }
}

void main() {
  test('صفحتين: الصفوف بتتجمع، المرشّح بيتنقل، ومفيش صف بيتكرر', () async {
    final repo = _Repo([
      HistoryPage(
        [_row('a', '2026-12-08T09:00:00.000Z'), _row('b', '2026-12-08T08:00:00.000Z')],
        nextBefore: '2026-12-08T08:00:00.000Z',
        nextBeforeId: 'b',
      ),
      HistoryPage([_row('c', '2026-12-08T07:00:00.000Z')]),
    ]);
    final c = HistoryCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(c.state.rows!.length, 2);
    expect(c.state.hasMore, isTrue);
    expect(repo.calls.first['limit'], kHistoryPageSize);
    expect(repo.calls.first['before'], isNull);

    await c.loadMore();
    expect(repo.calls[1]['before'], '2026-12-08T08:00:00.000Z');
    expect(repo.calls[1]['before_id'], 'b');
    expect(c.state.rows!.length, 3);
    expect(c.state.hasMore, isFalse);

    final ids = [for (final r in c.state.rows!) (r as Map)['id']];
    expect(ids.length, ids.toSet().length, reason: 'مفيش صف متكرر');
    expect(ids, ['a', 'b', 'c']);

    // خلصت الصفحات: مفيش نداء جديد
    await c.loadMore();
    expect(repo.calls.length, 2);
    await c.close();
  });

  test('سيرفر قديم من غير next_before: مفيش صفحة تانية ومفيش زر', () async {
    final repo = _Repo([
      HistoryPage([_row('a', '2026-12-08T09:00:00.000Z')]),
    ]);
    final c = HistoryCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(c.state.rows!.length, 1);
    expect(c.state.hasMore, isFalse);

    await c.loadMore();
    expect(repo.calls.length, 1, reason: 'من غير مرشّح مفيش نداء');
    await c.close();
  });

  test('صف رجع مكرر من السيرفر مبيتضافش تاني', () async {
    final repo = _Repo([
      HistoryPage(
        [_row('a', '2026-12-08T09:00:00.000Z')],
        nextBefore: '2026-12-08T09:00:00.000Z',
        nextBeforeId: 'a',
      ),
      HistoryPage([
        _row('a', '2026-12-08T09:00:00.000Z'),
        _row('b', '2026-12-08T08:00:00.000Z'),
      ]),
    ]);
    final c = HistoryCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    await c.loadMore();
    final ids = [for (final r in c.state.rows!) (r as Map)['id']];
    expect(ids, ['a', 'b']);
    await c.close();
  });

  test('فشل صفحة زيادة مبيغطّيش السجل الظاهر، والزر يفضل شغال', () async {
    final repo = _Fail();
    final c = HistoryCubit(repo: repo);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c.state.rows!.length, 1);

    await c.loadMore();
    expect(c.state.rows!.length, 1, reason: 'الصفوف الظاهرة فضلت');
    expect(c.state.failed, isFalse);
    expect(c.state.hasMore, isTrue, reason: 'المرشّح فضل عشان يعيد المحاولة');
    await c.close();
  });
}

class _Fail implements HistoryRepo {
  int n = 0;

  @override
  Future<HistoryPage> orders({
    int limit = kHistoryPageSize,
    String? before,
    String? beforeId,
  }) async {
    n++;
    if (n == 1) {
      return HistoryPage(
        [_row('a', '2026-12-08T09:00:00.000Z')],
        nextBefore: '2026-12-08T09:00:00.000Z',
        nextBeforeId: 'a',
      );
    }
    throw Exception('net');
  }
}
