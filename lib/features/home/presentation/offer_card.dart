import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';

/// كارت العرض المفتوح: تفاصيل الطلب، عداد الوقت، وقبول/رفض.
class OfferCard extends StatelessWidget {
  final Map<String, dynamic> offer;
  final Duration skew;
  final bool busy;
  final void Function(String action) onAction;

  const OfferCard({super.key, required this.offer, required this.skew, required this.busy, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final exp = DateTime.parse('${offer['offer_expires_at']}');
    final left = exp.difference(DateTime.now().add(skew)).inSeconds.clamp(0, 99999);
    final mm = (left ~/ 60).toString();
    final ss = (left % 60).toString().padLeft(2, '0');
    final dead = busy || left == 0;
    // أجر المندوب المتوقع على العرض: أقل مبلغ مضمون من السيرفر (offer.pay_floor.floor_total).
    // لو الرقم مش موجود أو صفر السطر مابيظهرش خالص، مش بنطبع "من 0 ج".
    final floorRaw = offer['pay_floor'] is Map ? (offer['pay_floor'] as Map)['floor_total'] : null;
    final floorNum = num.tryParse('${floorRaw ?? ''}');
    final payLine = (floorNum != null && floorNum > 0) ? yourPayLine(money(floorNum)) : null;
    return Card(
      color: kBrandTint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kBrand, width: 1.5)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(newOfferRef(offer['order_number']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
            Text('$mm:$ss', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kBrand)),
          ]),
          const SizedBox(height: 8),
          Text(fromStoreLine('${offer['store_name']}'), style: const TextStyle(fontWeight: FontWeight.w700)),
          if ('${offer['store_address'] ?? ''}'.isNotEmpty)
            Text('${offer['store_address']}', style: const TextStyle(color: kMuted)),
          const SizedBox(height: 6),
          Text(deliveryDistanceLine(offer['delivery_distance_km'])),
          Text(orderTotalLine(money(offer['total']), offer['payment_method'] == 'cash' ? kPaymentCash : kPaymentPaid)),
          if (payLine != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(payLine, style: const TextStyle(fontWeight: FontWeight.w800, color: kBrand)),
            ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: dead ? null : () => onAction('accept'),
                  child: const Text(kAccept, style: TextStyle(fontSize: 15)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: dead ? null : () => onAction('decline'),
                  child: const Text(kDecline, style: TextStyle(fontSize: 15)),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
