import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../theme.dart';
import 'home.dart';

Future<void> openMap(dynamic lat, dynamic lng) async {
  final la = num.tryParse('$lat'), ln = num.tryParse('$lng');
  if (la == null || ln == null) return;
  await launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$la,$ln&travelmode=driving'),
      mode: LaunchMode.externalApplication);
}

Future<void> callPhone(dynamic phone) async {
  final p = '${phone ?? ''}'.replaceAll(RegExp(r'[^0-9+]'), '');
  if (p.isEmpty) return;
  await launchUrl(Uri.parse('tel:$p'));
}

class OrderPanel extends StatefulWidget {
  final Map<String, dynamic> order;
  final Future<void> Function() onChanged;
  const OrderPanel({super.key, required this.order, required this.onChanged});
  @override
  State<OrderPanel> createState() => OrderPanelState();
}

class OrderPanelState extends State<OrderPanel> {
  final code = TextEditingController();
  bool busy = false;
  String? msg;
  String? payStore; // what the courier pays the store at pickup (kept per order)

  Map<String, dynamic> get o => widget.order;
  String get id => '${o['id']}';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getString('pay_store_$id');
      if (v != null && mounted) setState(() => payStore = v);
    });
  }

  Future<void> run(Future<void> Function() f) async {
    setState(() {
      busy = true;
      msg = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => msg = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verify(String purpose) => run(() async {
        final pos = await currentPosition();
        final r = await Api.call('POST', 'courier/orders/$id/verify',
            body: {'purpose': purpose, 'code': code.text.trim(), if (pos != null) 'lat': pos.latitude, if (pos != null) 'lng': pos.longitude});
        if (r['ok'] != true) {
          setState(() => msg = r['error'] == 'CODE_LOCKED' || (r['remaining'] ?? 1) == 0
              ? 'الكود اتقفل، كلّم الأدمن'
              : 'الكود غلط (باقي ${r['remaining'] ?? r['attempts_left'] ?? ''} محاولات)');
          return;
        }
        code.clear();
        if (purpose == 'pickup') {
          final ps = money(r['pay_store']);
          final p = await SharedPreferences.getInstance();
          await p.setString('pay_store_$id', ps);
          if (mounted) setState(() => payStore = ps);
          if (mounted && (num.tryParse('${r['pay_store']}') ?? 0) > 0) await _info('ادفع للتاجر $ps');
        } else {
          if (mounted) await _info('تم التسليم. أجرك: ${money(r['courier_fee'])}');
        }
        await widget.onChanged();
      });

  Future<void> returnConfirm() => run(() async {
        final r = await Api.call('POST', 'courier/orders/$id/return', body: {'code': code.text.trim()});
        if (r['ok'] != true) {
          setState(() => msg = (r['remaining'] ?? 1) == 0 ? 'محاولات كتير، كلّم الأدمن' : 'الكود غلط');
          return;
        }
        code.clear();
        if (mounted) await _info('تم الإرجاع. فلوس الطلب اتسجلت');
        await widget.onChanged();
      });

  // Customer did not answer / refused: the full failure rule applies (admin only handles "other problem").
  Future<void> fail() async {
    if (busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('العميل مبيردش أو رفض الاستلام؟'),
        content: const Text('هتسجّل فشل الطلب وترجّعه للتاجر.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لأ')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('أيوه، سجّل الفشل')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    run(() async {
      final pos = await currentPosition();
      final r = await Api.call('POST', 'courier/orders/$id/fail',
          body: {'reason': 'customer_no_answer', 'lat': pos?.latitude, 'lng': pos?.longitude});
      if (mounted) {
        await _info('رجّع الطلب للتاجر واطلب منه كود الإرجاع. أجرك: ${money(r['courier_fee'])}');
      }
      await widget.onChanged();
    });
  }

  Future<void> storeProblem() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('إبلاغ الأدمن بمشكلة'),
        content: TextField(controller: c, maxLength: 200, decoration: const InputDecoration(hintText: 'اكتب المشكلة (مقفول، مش جاهز...)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('إبلاغ الأدمن')),
        ],
      ),
    );
    if (ok != true) return;
    run(() async {
      await Api.call('POST', 'courier/orders/$id/store-problem', body: {'note': c.text.trim()});
      if (mounted) await _info('الأدمن اتبلّغ');
    });
  }

  Future<void> _info(String t) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
        ),
      );

  Widget codeBox(String hint, VoidCallback onGo, String button) => Column(children: [
        TextField(
          controller: code,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 30, letterSpacing: 10, fontWeight: FontWeight.w800),
          decoration: InputDecoration(labelText: hint, border: const OutlineInputBorder(), counterText: ''),
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, height: 56, child: FilledButton(onPressed: busy ? null : onGo, child: Text(button))),
      ]);

  Widget btn(String t, VoidCallback f, {bool outlined = true, Color? color}) => SizedBox(
        width: double.infinity,
        height: 54,
        child: outlined
            ? OutlinedButton(style: color == null ? null : OutlinedButton.styleFrom(foregroundColor: color), onPressed: busy ? null : f, child: Text(t))
            : FilledButton(onPressed: busy ? null : f, child: Text(t)),
      );

  @override
  Widget build(BuildContext context) {
    final failed = o['courier_failed_at'] != null;
    final pickedUp = o['pickup_verified_at'] != null;
    final atStore = o['arrived_store_at'] != null;
    final atCustomer = o['arrived_customer_at'] != null;
    final cash = o['payment_method'] == 'cash';

    Widget stepChip(int n, String label, bool done, bool current) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: current ? kBrand : (done ? kBrandTint : Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: current || done ? kBrand : kLine),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(done ? Icons.check_circle : Icons.circle_outlined, size: 18, color: current ? Colors.white : kBrand),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: current ? Colors.white : kInk)),
            ]),
          ),
        );

    final children = <Widget>[
      Text('طلب #${o['order_number']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      if (!failed)
        Row(children: [
          stepChip(1, 'استلام من التاجر', pickedUp, !pickedUp),
          const SizedBox(width: 8),
          stepChip(2, 'توصيل للعميل', false, pickedUp),
        ]),
      if (!failed) const SizedBox(height: 14),
    ];

    final items = (o['items'] as List?) ?? const [];
    if (items.isNotEmpty && !failed) {
      children.addAll([
        const Text('تفاصيل الطلب (راجعها مع التاجر)', style: TextStyle(fontWeight: FontWeight.w800, color: kMuted, fontSize: 14)),
        const SizedBox(height: 6),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
                '${i['qty']}× ${i['name']}${'${i['variant'] ?? ''}'.isNotEmpty ? ' (${i['variant']})' : ''}${'${i['notes'] ?? ''}'.isNotEmpty ? ' - ${i['notes']}' : ''}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
        const Divider(height: 18),
      ]);
    }

    if (failed) {
      children.addAll([
        const Text('الطلب فشل. رجّعه للتاجر', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.red)),
        const SizedBox(height: 6),
        Text('التاجر: ${o['store_name']}'),
        btn('كلّم التاجر', () => callPhone(o['store_phone'])),
        const SizedBox(height: 8),
        btn('روح للتاجر', () => openMap(o['store_lat'], o['store_lng'])),
        const SizedBox(height: 12),
        codeBox('كود الإرجاع من التاجر', returnConfirm, 'تأكيد الإرجاع'),
      ]);
    } else if (!pickedUp) {
      children.addAll([
        Text('استلم من التاجر: ${o['store_name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        if ('${o['store_address'] ?? ''}'.isNotEmpty) Text('${o['store_address']}', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: btn('موقع التاجر', () => openMap(o['store_lat'], o['store_lng']))),
          const SizedBox(width: 8),
          Expanded(child: btn('كلّم التاجر', () => callPhone(o['store_phone']))),
        ]),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: kBrandTint, borderRadius: BorderRadius.circular(10)),
          child: Text((num.tryParse('${o['pay_store_amount']}') ?? 0) > 0 ? 'ادفع للتاجر: ${money(o['pay_store_amount'])}' : 'متدفعش للتاجر',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: o['status'] == 'ready' ? Colors.green.shade100 : Colors.orange.shade50, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(o['status'] == 'ready' ? Icons.check_circle : Icons.hourglass_top,
                color: o['status'] == 'ready' ? Colors.green.shade800 : Colors.orange.shade800),
            const SizedBox(width: 8),
            Text(o['status'] == 'ready' ? 'الطلب جاهز، اطلع استلمه' : 'التاجر لسه بيجهّز الطلب',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
        ),
        const SizedBox(height: 10),
        if (!atStore) const Text('خانة الكود هتظهر أول ما توصل للتاجر', style: TextStyle(color: kMuted)),
        if (atStore) codeBox('كود الاستلام من التاجر', () => verify('pickup'), 'استلمت الطلب'),
      ]);
    } else {
      final addr = [
        '${o['delivery_address'] ?? ''}',
        if ('${o['address_landmark'] ?? ''}'.isNotEmpty) 'علامة: ${o['address_landmark']}',
        if ('${o['building_number'] ?? ''}'.isNotEmpty) 'عمارة ${o['building_number']}',
        if ('${o['floor_number'] ?? ''}'.isNotEmpty) 'دور ${o['floor_number']}',
        if ('${o['apartment_number'] ?? ''}'.isNotEmpty) 'شقة ${o['apartment_number']}',
      ].where((s) => s.isNotEmpty).join(' · ');
      children.addAll([
        Text('وصّل لـ: ${o['customer_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        if ('${o['customer_phone'] ?? ''}'.isNotEmpty) Text('${o['customer_phone']}', style: const TextStyle(color: kMuted)),
        Text(addr),
        if ('${o['customer_notes'] ?? ''}'.isNotEmpty) Text('ملاحظات: ${o['customer_notes']}', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: kBrandTint, borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (payStore != null && (num.tryParse('${o['pay_store_amount']}') ?? 0) > 0) Text('دفعت للتاجر: $payStore'),
            Text(cash ? 'حصّل من العميل: ${money(o['total'])}' : 'مدفوع أونلاين، متحصّلش حاجة',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: btn('موقع العميل', () => openMap(o['delivery_lat'], o['delivery_lng']))),
          const SizedBox(width: 8),
          Expanded(child: btn('كلّم العميل', () => callPhone(o['customer_phone']))),
        ]),
        const SizedBox(height: 10),
        if (!atCustomer) const Text('خانة الكود هتظهر أول ما توصل للعميل', style: TextStyle(color: kMuted)),
        if (atCustomer) codeBox('كود التسليم من العميل', () => verify('delivery'), 'تم التسليم'),
      ]);
    }

    if (msg != null) children.addAll([const SizedBox(height: 8), Text(msg!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700))]);

    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
    );
  }
}
