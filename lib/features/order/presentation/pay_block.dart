import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/format.dart';

/// أجر المندوب كقسم منفصل تمامًا عن فلوس العميل وفلوس المتجر.
/// الأرقام بتيجي من السيرفر (private.courier_pay) مش محسوبة في الواجهة.
///
/// 2026-12-09 (قرار أحمد): بانل الطلب الحالي بيعرض **الإجمالي بس** — قبل القبول وبعده.
/// التفصيل بأربع بنود مكانه صفحة تفاصيل الطلب في السجل والمحفظة، مش هنا.
Widget? orderPayBlock(Map<String, dynamic> o, {bool details = true}) {
  final pay = o['courier_pay'];
  if (pay is! Map || pay['parts'] is! Map) return null;
  final parts = (pay['parts'] as Map?) ?? const {};
  final km = (pay['km'] as Map?) ?? const {};
  final rates = (pay['rates'] as Map?) ?? const {};
  // الكيلومترات وسعر الكيلو أرقام مجردة مش مبالغ، فمش بنستخدم money() عليها.
  String plain(dynamic v) {
    final x = num.tryParse('${v ?? 0}') ?? 0;
    return x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toStringAsFixed(2);
  }

  final pk = num.tryParse('${km['pickup'] ?? 0}') ?? 0;
  final dk = num.tryParse('${km['delivery'] ?? 0}') ?? 0;
  final header = Text(o['status'] == 'delivered' ? kYourPay : kYourExpectedPay,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15));
  final total = Text(payTotalLine(money(pay['total'])),
      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.green.shade900));
  if (!details) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [header, total]);
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    header,
    Text(payDistanceLine(kPayPickupDistance, plain(pk), plain(rates['per_km_pickup']), money(parts['pickup_distance'])),
        style: const TextStyle(fontSize: 13)),
    Text(payLine(kPayPickup, money(parts['pickup_fee'])), style: const TextStyle(fontSize: 13)),
    Text(payDistanceLine(kPayDeliveryDistance, plain(dk), plain(rates['per_km_delivery']), money(parts['delivery_distance'])),
        style: const TextStyle(fontSize: 13)),
    Text(payLine(kPayDelivery, money(parts['delivery_fee'])), style: const TextStyle(fontSize: 13)),
    total,
  ]);
}
