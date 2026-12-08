import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';

/// التلات صناديق (فلوس الطلب / رسوم سحابة / أجرك) والصافي، وجزء مكونات الأجر.
class BalanceBoxes extends StatelessWidget {
  final Map<String, dynamic> b;

  /// مكونات أجر آخر ٥ طلبات من السيرفر (pay_parts_recent) — مش تفصيل وهمي للرصيد.
  final Map<String, dynamic>? parts;

  const BalanceBoxes(this.b, {this.parts, super.key});

  Widget _box(String label, dynamic v) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          decoration:
              BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
          child: Column(children: [
            Text(label, style: const TextStyle(fontSize: 13, color: kMuted)),
            const SizedBox(height: 8),
            Text(money(v), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final net = num.tryParse('${b['net']}') ?? 0;
    final line = net == 0 ? kWalletSettled : (net > 0 ? walletYouOwe(money(net)) : walletOwesYou(money(-net)));
    final p = parts;
    return Column(children: [
      Row(children: [
        _box(kWalletOrderMoney, b['order_money']),
        const SizedBox(width: 8),
        _box(kWalletSahabaFee, b['sahaba_fee']),
        const SizedBox(width: 8),
        // أجر المندوب بيوصل من السيرفر بالسالب لأنه بيتخصم من اللي عليه،
        // فبيتعرض بإشارته عشان التلات صناديق تجمع بالظبط على الصافي.
        _box(kWalletYourPay, b['courier_pay']),
      ]),
      const SizedBox(height: 8),
      // سطر الحسبة: بيشرح إشارة «أجرك» عشان الصناديق تتقري صح من غير ما تتغير أرقامها.
      const Text(
        kWalletNetFormula,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: kMuted),
      ),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: kBrandTint, borderRadius: BorderRadius.circular(12)),
        child: Text(walletNet(line), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      if (p != null && (num.tryParse('${p['n']}') ?? 0) > 0) ...[
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration:
              BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(payPartsTitle(p['n']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 6),
            Text('مسافة الاستلام: ${money(p['pickup_distance'])}', style: const TextStyle(fontSize: 13)),
            Text('الاستلام: ${money(p['pickup_fee'])}', style: const TextStyle(fontSize: 13)),
            Text('مسافة التسليم: ${money(p['delivery_distance'])}', style: const TextStyle(fontSize: 13)),
            Text('التسليم: ${money(p['delivery_fee'])}', style: const TextStyle(fontSize: 13)),
            Text('$kPayPartsOrderFee: ${money(p['order_fee'])}', style: const TextStyle(fontSize: 13)),
            Text('$kPayPartsReturnDistance: ${money(p['return_distance'])}', style: const TextStyle(fontSize: 13)),
            Text('$kPayPartsTotal: ${money(p['total'])}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          ]),
        ),
      ],
    ]);
  }
}
