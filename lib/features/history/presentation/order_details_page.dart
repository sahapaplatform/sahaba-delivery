import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import 'history_list.dart' show orderKind, orderPay;

/// تفاصيل طلب قديم كامل: الحالة، الأجر ومكوناته، الأوقات، والدفع.
class OrderDetailsPage extends StatelessWidget {
  final Map<String, dynamic> order;
  const OrderDetailsPage(this.order, {super.key});

  Widget _line(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 14, color: bold ? null : kMuted, fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
          Text(value, style: TextStyle(fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w700)),
        ]),
      );

  Widget _block(List<Widget> kids, {Color? bg}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: bg ?? Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: bg == null ? kLine : Colors.transparent)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: kids),
      );

  @override
  Widget build(BuildContext context) {
    final o = order;
    final (label, color) = orderKind(o);
    final p = orderPay(o);
    final parts = p['parts'] is Map ? Map<String, dynamic>.from(p['parts'] as Map) : <String, dynamic>{};
    num part(String k) => num.tryParse('${parts[k]}') ?? 0;
    final at = parseTime(o['closed_at']);
    final times = <(String, DateTime?)>[
      (kHistoryAcceptedAt, parseTime(o['courier_assigned_at'])),
      (kHistoryArrivedStoreAt, parseTime(o['arrived_store_at'])),
      (kHistoryPickedUpAt, parseTime(o['pickup_verified_at'])),
      (kHistoryArrivedCustomerAt, parseTime(o['arrived_customer_at'])),
      (kHistoryClosedAt, at),
    ].where((e) => e.$2 != null).toList();
    return Scaffold(
      appBar: AppBar(toolbarHeight: 44, title: Text(orderNumberRef(o['order_number']), style: const TextStyle(fontSize: 16))),
      body: ListView(padding: const EdgeInsets.all(10), children: [
        _block([
          Text('${o['store_name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Row(children: [
            Expanded(child: Text(at == null ? '' : dayMonth(at), style: const TextStyle(fontSize: 14, color: kMuted))),
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
          ]),
        ]),
        const SizedBox(height: 8),
        _block([
          _line(kHistoryPay, money(o['courier_fee']), bold: true),
          // رسم الأوردر جزء من الأجر — لازم يبان عشان البنود المعروضة تجمع على الإجمالي.
          if (part('order_fee') > 0) _line(kHistoryOrderFee, money(part('order_fee'))),
          if (part('pickup_fee') > 0) _line(kHistoryPickupFee, money(part('pickup_fee'))),
          if (part('pickup_distance') > 0) _line(kHistoryPickupDistance, money(part('pickup_distance'))),
          if (part('delivery_fee') > 0) _line(kHistoryDeliveryFee, money(part('delivery_fee'))),
          if (part('delivery_distance') > 0) _line(kHistoryDeliveryDistance, money(part('delivery_distance'))),
          if (part('return_distance') > 0) _line(kHistoryReturnDistance, money(part('return_distance'))),
        ], bg: kBrandTint),
        if (times.isNotEmpty) ...[
          const SizedBox(height: 8),
          _block([for (final e in times) _line(e.$1, hhmm(e.$2!))]),
        ],
        const SizedBox(height: 8),
        _block([
          _line(kHistoryOrderNumber, '${o['order_number']}'),
          _line(kHistoryPayment, o['payment_method'] == 'cash' ? kPaymentCash : kPaymentPaid),
        ]),
      ]),
    );
  }
}
