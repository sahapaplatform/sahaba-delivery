import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/history_repo.dart';
import '../state/history_cubit.dart';
import 'order_details_page.dart';

/// (نص الحالة، لونها) لنهاية الطلب.
(String, Color) orderKind(Map<String, dynamic> o) {
  switch (orderPay(o)['kind']) {
    case 'delivered':
      return (kHistoryDelivered, kBrand);
    case 'failed_after_pickup':
      return (kHistoryFailedAfterPickup, Colors.red);
    case 'failed_before_pickup':
      return (kHistoryFailedBeforePickup, Colors.red);
    case 'cancelled_after_assign':
      return (kHistoryCancelled, Colors.orange.shade800);
  }
  return (
    o['status'] == 'cancelled' ? kHistoryCancelled : kHistoryClosed,
    kMuted,
  );
}

/// تفاصيل أجر الطلب من السيرفر (private.courier_pay).
Map<String, dynamic> orderPay(Map<String, dynamic> o) {
  final p = o['courier_pay'];
  return p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
}

BoxDecoration _box([Color? bg]) => BoxDecoration(
  color: bg ?? Colors.white,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: bg == null ? kLine : Colors.transparent),
);

/// الطلبات السابقة ككروت مختصرة. الضغط على واحد بيفتح تفاصيله.
class HistoryList extends StatelessWidget {
  /// داتا جاهزة للعرض في لقطات الشاشة بدون سيرفر.
  final List? preview;

  /// بيتحقن fake في الاختبارات.
  final HistoryRepo? repo;

  const HistoryList({super.key, this.preview, this.repo});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => HistoryCubit(repo: repo, preview: preview),
    child: const _HistoryView(),
  );
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) => BlocBuilder<HistoryCubit, HistoryState>(
    builder: (context, st) => _content(context, st),
  );

  Widget _content(BuildContext context, HistoryState st) {
    if (st.failed) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(kHistoryFailed, style: TextStyle(color: kMuted)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: context.read<HistoryCubit>().retry,
                child: const Text(kRetry),
              ),
            ],
          ),
        ),
      );
    }
    final rows = st.rows;
    if (rows == null) return const LoadingState();
    if (rows.isEmpty) return const EmptyState(kHistoryEmpty);
    return Column(
      children: [
        for (final x in rows) ...[
          _card(context, Map<String, dynamic>.from(x as Map)),
          const SizedBox(height: 8),
        ],
        if (st.hasMore) _more(context, st),
      ],
    );
  }

  /// زر «عرض المزيد»: بيجيب الصفحة اللي بعدها بمرشّح السيرفر.
  /// مبيظهرش لو السيرفر مش بيرجّع مرشّح (نسخة قديمة) — يعني مفيش صفحة تانية.
  Widget _more(BuildContext context, HistoryState st) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: st.loadingMore
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(
                onPressed: context.read<HistoryCubit>().loadMore,
                child: const Text(kHistoryMore),
              ),
      );

  Widget _card(BuildContext context, Map<String, dynamic> o) {
    final (label, color) = orderKind(o);
    final at = parseTime(o['closed_at']);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => OrderDetailsPage(o))),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: _box(),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${o['store_name']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '#${o['order_number']}${at == null ? '' : ' · ${dayMonth(at)} · ${hhmm(at)}'}',
                    style: const TextStyle(fontSize: 13, color: kMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  money(o['courier_fee']),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_left, color: kMuted),
          ],
        ),
      ),
    );
  }
}
