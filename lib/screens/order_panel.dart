import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/network/api.dart';
import '../core/network/api_error.dart';
import '../core/theme/app_colors.dart';
import 'home.dart';
import '../core/widgets/otp_code.dart';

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

// pay_store_<id> هو المبلغ اللي المندوب هيدفعه للتاجر وقت الاستلام. ليه لازمة بس
// وهو معاه الطلب شغال. أول ما الطلب يخلص (تسليم/إلغاء/إرجاع) الرقم ده بيتمسح من
// الجهاز، عشان مايفضلش محفوظ على الموبايل من غير سبب.
Future<void> prunePayStore(String? keepOrderId) async {
  final p = await SharedPreferences.getInstance();
  for (final k in p.getKeys().where((k) => k.startsWith('pay_store_')).toList()) {
    if (keepOrderId == null || k != 'pay_store_$keepOrderId') await p.remove(k);
  }
}

Future<void> forgetPayStore(String orderId) async {
  final p = await SharedPreferences.getInstance();
  await p.remove('pay_store_$orderId');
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
  double k = 1.0;
  bool fillMode = false; // grows with the screen height so the card fills the screen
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
              ? 'الكود اتقفل، كلّم الدعم'
              : 'الكود غلط (باقي ${r['remaining'] ?? r['attempts_left'] ?? ''} محاولات)');
          return;
        }
        code.clear();
        if (purpose == 'pickup') {
          // بنخزّن الرقم الخام مش نص منسق: "100 ج" مش قابل للتحويل لرقم بعد كده.
          final raw = r['pay_store'] == null ? null : '${num.tryParse('${r['pay_store']}') ?? ''}';
          final p = await SharedPreferences.getInstance();
          if (raw != null && raw.isNotEmpty) await p.setString('pay_store_$id', raw);
          if (mounted) setState(() => payStore = raw);
          if (mounted && (num.tryParse('$raw') ?? 0) > 0) await _info('ادفع للتاجر ${money(raw)}');
        } else {
          // الطلب خلص: المبلغ اللي كان هيتدفع للتاجر مالوش لازمة على الجهاز بعد كده
          await forgetPayStore(id);
          if (mounted) setState(() => payStore = null);
          if (mounted) await _info('تم التسليم. أجرك: ${money(r['courier_fee'])}');
        }
        await widget.onChanged();
      });

  Future<void> returnConfirm() => run(() async {
        final r = await Api.call('POST', 'courier/orders/$id/return', body: {'code': code.text.trim()});
        if (r['ok'] != true) {
          setState(() => msg = (r['remaining'] ?? 1) == 0 ? 'محاولات كتير، كلّم الدعم' : 'الكود غلط');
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
        content: const Text('هتبعت طلب فشل للدعم. الطلب مش بيتقفل غير لما الدعم يوافق.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لأ')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('أيوه، ابعت للدعم')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    run(() async {
      final pos = await currentPosition();
      await Api.call('POST', 'courier/orders/$id/fail',
          body: {'reason': 'customer_no_answer', 'lat': pos?.latitude, 'lng': pos?.longitude});
      if (mounted) await _info('الطلب اتبعت للدعم. استنى الموافقة.');
      await widget.onChanged();
    });
  }

  Future<void> storeProblem() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('إبلاغ الدعم بمشكلة'),
        content: TextField(controller: c, maxLength: 200, decoration: const InputDecoration(hintText: 'اكتب المشكلة (مقفول، مش جاهز...)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('إبلاغ الدعم')),
        ],
      ),
    );
    if (ok != true) return;
    run(() async {
      await Api.call('POST', 'courier/orders/$id/store-problem', body: {'note': c.text.trim()});
      if (mounted) await _info('الدعم اتبلّغ');
    });
  }

  Future<void> _info(String t) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
        ),
      );

  Widget codeBox(String hint, VoidCallback onGo, String button, {bool enabled = true}) {
    final boxes = Semantics(
      label: hint,
      child: OtpCode(controller: code, length: 4, k: k),
    );
    final col = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (fillMode)
        Expanded(
          child: LayoutBuilder(builder: (c, b) {
            final h = b.maxHeight < 56 * k ? b.maxHeight : 56 * k;
            return Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(width: b.maxWidth, height: h, child: boxes),
            );
          }),
        )
      else
        SizedBox(height: 52 * k, child: boxes),
      const SizedBox(height: 8),
      SizedBox(
        height: 46 * k,
        child: FilledButton(
            onPressed: busy || !enabled ? null : onGo,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(button, maxLines: 1))),
      ),
    ]);
    return fillMode ? Expanded(flex: 2, child: col) : col;
  }

  Widget btn(String t, VoidCallback f, {bool outlined = true, Color? color}) => SizedBox(
        width: double.infinity,
        height: fillMode ? null : 40 * k,
        child: outlined
            ? OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: Size(48, 40 * k), foregroundColor: color, textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                onPressed: busy ? null : f,
                child: Text(t))
            : FilledButton(style: FilledButton.styleFrom(minimumSize: Size(48, 40 * k)), onPressed: busy ? null : f, child: Text(t)),
      );

  String itemLine(dynamic i) =>
      '${i['qty']}× ${i['name']}${'${i['variant'] ?? ''}'.isNotEmpty ? ' (${i['variant']})' : ''}${'${i['notes'] ?? ''}'.isNotEmpty ? ' - ${i['notes']}' : ''}';

  // Up to 3 one-line items; the rest open in a dialog so nothing is hidden from the courier.
  List<Widget> itemsBlock(List items) {
    final shown = (items.length <= 3 ? items : items.take(2)).toList();
    return [
      const Text('تفاصيل الطلب (راجعها مع التاجر)', style: TextStyle(fontWeight: FontWeight.w800, color: kMuted, fontSize: 13)),
      const SizedBox(height: 2),
      for (final i in shown) Text(itemLine(i), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      if (items.length > shown.length)
        InkWell(
          onTap: () => showDialog<void>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('تفاصيل الطلب'),
              content: SingleChildScrollView(child: Text(items.map(itemLine).join('\n'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('+${items.length - shown.length} أصناف تانية (اضغط)', style: const TextStyle(fontWeight: FontWeight.w800, color: kBrand, fontSize: 14)),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, c) {
        final h = c.hasBoundedHeight ? c.maxHeight : 0.0;
        k = h > 0 ? (h / 470).clamp(1.0, 1.5) : 1.0;
        fillMode = h > 0;
        return MediaQuery(
          data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(k)),
          child: card(ctx, h),
        );
      });

  Widget card(BuildContext context, double h) {
    final failed = o['courier_failed_at'] != null;
    final pickedUp = o['pickup_verified_at'] != null;
    final atStore = o['arrived_store_at'] != null;
    final atCustomer = o['arrived_customer_at'] != null;
    final cash = o['payment_method'] == 'cash';
    // مبلغ التاجر: null مش صفر. على الطلبات الكاش بس، الحقل الناقص بيقفل الاستلام.
    final rawStore = o['pay_store_amount'];
    final storeAmount = num.tryParse('${rawStore}') ?? 0;
    final storeUnknown = cash && (rawStore == null || num.tryParse('${rawStore}') == null);
    final paidToStore = (num.tryParse('${o['paid_to_store_amount']}') ?? num.tryParse('${payStore ?? ''}') ?? 0).abs();
    final storeRefunded = (num.tryParse('${o['store_refund_amount']}') ?? 0).abs();

    Widget stepChip(int n, String label, bool done, bool current) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
            decoration: BoxDecoration(
              color: current ? kBrand : (done ? kBrandTint : Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: current || done ? kBrand : kLine),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(done ? Icons.check_circle : Icons.circle_outlined, size: 16, color: current ? Colors.white : kBrand),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: current ? Colors.white : kInk)),
            ]),
          ),
        );

    final fill = h > 0;
    // A block: when the card has a fixed height, every block gets the same height (flex),
    // with the same gap between all of them. Content shrinks to fit its block.
    Widget tile(Widget w, {int flex = 1, Color? bg}) {
      final box = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: bg ?? Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: bg == null ? kLine : Colors.transparent)),
        child: fill
            ? LayoutBuilder(builder: (c, b) => FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: SizedBox(width: b.maxWidth, child: w)))
            : w,
      );
      return fill ? Expanded(flex: flex, child: box) : box;
    }

    // قرار المالك 2026-12-07: أجر المندوب قسم منفصل تمامًا عن فلوس العميل وفلوس المتجر،
    // بأربع خانات + الإجمالي. الأرقام بتيجي من السيرفر (private.courier_pay) مش محسوبة في الواجهة.
    Widget? payBlock() {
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
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(o['status'] == 'delivered' ? 'أجرك' : 'أجرك المتوقع', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        Text('مسافة الاستلام: ${plain(pk)} كم بسعر ${plain(rates['per_km_pickup'])} ج/كم = ${money(parts['pickup_distance'])}', style: const TextStyle(fontSize: 13)),
        Text('الاستلام: ${money(parts['pickup_fee'])}', style: const TextStyle(fontSize: 13)),
        Text('مسافة التسليم: ${plain(dk)} كم بسعر ${plain(rates['per_km_delivery'])} ج/كم = ${money(parts['delivery_distance'])}', style: const TextStyle(fontSize: 13)),
        Text('التسليم: ${money(parts['delivery_fee'])}', style: const TextStyle(fontSize: 13)),
        Text('إجمالي أجرك: ${money(pay['total'])}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.green.shade900)),
      ]);
    }

    Widget rowTile(List<Widget> kids) {
      final r = Row(crossAxisAlignment: fill ? CrossAxisAlignment.stretch : CrossAxisAlignment.center, children: [
        for (var i = 0; i < kids.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: kids[i])],
      ]);
      return fill ? Expanded(child: r) : r;
    }

    final items = (o['items'] as List?) ?? const [];
    final blocks = <Widget>[];
    if (failed) {
      blocks.addAll([
        tile(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('الطلب فشل. رجّعه للتاجر', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.red)),
          Text('التاجر: ${o['store_name']}'),
          if (cash && paidToStore > 0)
            Text(storeRefunded > 0
                    ? 'التاجر رجّعلك ${money(storeRefunded)} من ${money(paidToStore)}'
                    : 'خد فلوسك من التاجر: ${money(paidToStore)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.red)),
        ])),
        rowTile([btn('روح للتاجر', () => openMap(o['store_lat'], o['store_lng'])), btn('كلّم التاجر', () => callPhone(o['store_phone']))]),
        codeBox('كود الإرجاع', returnConfirm, 'تأكيد الإرجاع'),
      ]);
    } else {
      if (items.isNotEmpty) blocks.add(tile(Column(crossAxisAlignment: CrossAxisAlignment.start, children: itemsBlock(items)), flex: 2));
      if (!pickedUp) {
        blocks.addAll([
          tile(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('استلم من التاجر: ${o['store_name']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            if ('${o['store_address'] ?? ''}'.isNotEmpty) Text('${o['store_address']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 14)),
          ]), flex: 2),
          tile(
              Text(storeUnknown
                      ? 'مش قادر أحدد مبلغ التاجر — كلّم الدعم'
                      : (storeAmount > 0 ? 'ادفع للتاجر: ${money(rawStore)}' : 'متدفعش للتاجر'),
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: storeUnknown ? Colors.red.shade800 : kInk)),
              bg: storeUnknown ? Colors.red.shade50 : kBrandTint),
          if (payBlock() != null) tile(payBlock()!, bg: Colors.green.shade50, flex: 2),
          tile(
              Row(children: [
                Icon(o['status'] == 'ready' ? Icons.check_circle : Icons.hourglass_top, color: o['status'] == 'ready' ? Colors.green.shade800 : Colors.orange.shade800),
                const SizedBox(width: 8),
                Expanded(child: Text(o['status'] == 'ready' ? 'الطلب جاهز، اطلع استلمه' : 'التاجر لسه بيجهّز الطلب', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
              ]),
              bg: o['status'] == 'ready' ? Colors.green.shade100 : Colors.orange.shade50),
          rowTile([btn('موقع التاجر', () => openMap(o['store_lat'], o['store_lng'])), btn('كلّم التاجر', () => callPhone(o['store_phone']))]),
          if (atStore) codeBox('كود الاستلام', () => verify('pickup'), 'استلمت الطلب', enabled: !storeUnknown),
        ]);
      } else {
        final addr = [
          '${o['delivery_address'] ?? ''}',
          if ('${o['address_landmark'] ?? ''}'.isNotEmpty) 'علامة: ${o['address_landmark']}',
          if ('${o['building_number'] ?? ''}'.isNotEmpty) 'عمارة ${o['building_number']}',
          if ('${o['floor_number'] ?? ''}'.isNotEmpty) 'دور ${o['floor_number']}',
          if ('${o['apartment_number'] ?? ''}'.isNotEmpty) 'شقة ${o['apartment_number']}',
        ].where((s) => s.isNotEmpty).join(' · ');
        blocks.addAll([
          tile(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('وصّل لـ: ${o['customer_name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              if ('${o['customer_phone'] ?? ''}'.isNotEmpty) Text('${o['customer_phone']}', textDirection: TextDirection.ltr, style: const TextStyle(color: kMuted, fontSize: 14)),
            ]),
            Text(addr, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
            if ('${o['customer_notes'] ?? ''}'.isNotEmpty) Text('ملاحظات: ${o['customer_notes']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 14)),
          ]), flex: 2),
          tile(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (paidToStore > 0) Text('دفعت للتاجر: ${money(paidToStore)}', style: const TextStyle(fontSize: 14)),
                Text(cash
                    ? 'حصّل من العميل: ${money(o['collect_from_customer'] ?? o['total'])}'
                    : 'متحصّلش من العميل (مدفوع أونلاين)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ]),
              bg: kBrandTint),
          if (payBlock() != null) tile(payBlock()!, bg: Colors.green.shade50, flex: 2),
          rowTile([btn('موقع العميل', () => openMap(o['delivery_lat'], o['delivery_lng'])), btn('كلّم العميل', () => callPhone(o['customer_phone']))]),
          if (atCustomer) codeBox('كود التسليم', () => verify('delivery'), 'تم التسليم'),
        ]);
      }
    }
    if (!failed && o['fail_pending'] == true) {
      blocks.insert(atCustomer ? blocks.length - 1 : blocks.length, tile(const Row(children: [Icon(Icons.hourglass_top, color: Colors.orange), SizedBox(width: 8), Text('مستني موافقة الدعم على الفشل', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))]), bg: Colors.orange.shade50));
    } else if (!failed && o['fail_rejected_at'] != null) {
      blocks.insert(atCustomer ? blocks.length - 1 : blocks.length, tile(const Row(children: [Icon(Icons.info_outline, color: Colors.red), SizedBox(width: 8), Text('الدعم رفض الفشل. كمّل التوصيل', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))]), bg: Colors.red.shade50));
    }
    if (msg != null) blocks.add(Text(msg!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)));

    final gap = fill ? 8.0 : 6.0;
    final header = Row(children: [
      Text('#${o['order_number']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(width: 8),
      if (!failed) ...[
        stepChip(1, 'استلام', pickedUp, !pickedUp),
        const SizedBox(width: 6),
        stepChip(2, 'توصيل', false, pickedUp),
      ] else
        const Text('طلب فاشل', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red)),
    ]);
    final col = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      header,
      for (final b in blocks) ...[SizedBox(height: gap), b],
    ]);
    return Card(child: Padding(padding: EdgeInsets.all(fill ? 10 : 12), child: col));
  }
}
