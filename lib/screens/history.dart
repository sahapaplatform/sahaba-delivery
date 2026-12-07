import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import 'home.dart' show money;

const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

DateTime? _t(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String _day(DateTime d) => '${d.day} ${_months[d.month - 1]}';

Map<String, dynamic> _pay(Map<String, dynamic> o) {
  final d = o['courier_fee_details'];
  final p = d is Map ? d['pay'] : null;
  return p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
}

// (label, color) for the closing kind of an order.
(String, Color) _kind(Map<String, dynamic> o) {
  switch (_pay(o)['kind']) {
    case 'delivered':
      return ('تم التوصيل', kBrand);
    case 'failed_after_pickup':
      return ('فشل وارتجع', Colors.red);
    case 'failed_before_pickup':
      return ('فشل قبل الاستلام', Colors.red);
    case 'cancelled_after_assign':
      return ('اتلغى', Colors.orange.shade800);
  }
  return (o['status'] == 'cancelled' ? 'اتلغى' : 'اتقفل', kMuted);
}

BoxDecoration _box([Color? bg]) => BoxDecoration(
    color: bg ?? Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: bg == null ? kLine : Colors.transparent));

// Past orders as compact cards. Tap one for the full details.
class OrderHistory extends StatefulWidget {
  final List? preview;
  const OrderHistory({super.key, this.preview});
  @override
  State<OrderHistory> createState() => _OrderHistoryState();
}

class _OrderHistoryState extends State<OrderHistory> {
  List? rows;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.preview != null) {
      rows = widget.preview;
    } else {
      load();
    }
  }

  Future<void> load() async {
    try {
      final r = await Api.call('GET', 'courier/history');
      if (mounted) setState(() {
        rows = (r['orders'] as List?) ?? const [];
        failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
      // محاولة تانية لوحدها كل ٥ ثوانى (٦ مرات) بدل ما الشاشة تقعد على السبندر للأبد.
      if (mounted && rows == null && _tries++ < 6) {
        _retry?.cancel();
        _retry = Timer(const Duration(seconds: 5), () {
          if (mounted) load();
        });
      }
    }
  }

  int _tries = 0;
  Timer? _retry;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('مقدرناش نحمّل الطلبات', style: TextStyle(color: kMuted)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() => failed = false);
                load();
              },
              child: const Text('حاول تاني'),
            ),
          ]),
        ),
      );
    }
    final r = rows;
    if (r == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('بيحاول يتصل…', style: TextStyle(color: kMuted)),
          ]),
        ),
      );
    }
    if (r.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('مفيش طلبات سابقة', style: TextStyle(color: kMuted))));
    return Column(children: [
      for (final x in r) ...[
        _card(context, Map<String, dynamic>.from(x as Map)),
        const SizedBox(height: 8),
      ],
    ]);
  }

  Widget _card(BuildContext context, Map<String, dynamic> o) {
    final (label, color) = _kind(o);
    final at = _t(o['closed_at']);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderDetails(o))),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: _box(),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${o['store_name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text('#${o['order_number']}${at == null ? '' : ' · ${_day(at)} · ${_hm(at)}'}', style: const TextStyle(fontSize: 13, color: kMuted)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(o['courier_fee']), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          ]),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_left, color: kMuted),
        ]),
      ),
    );
  }
}

class OrderDetails extends StatelessWidget {
  final Map<String, dynamic> o;
  const OrderDetails(this.o, {super.key});

  Widget line(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: bold ? null : kMuted, fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
          Text(value, style: TextStyle(fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w700)),
        ]),
      );

  Widget block(List<Widget> kids, {Color? bg}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: _box(bg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: kids),
      );

  @override
  Widget build(BuildContext context) {
    final (label, color) = _kind(o);
    final p = _pay(o);
    final parts = p['parts'] is Map ? Map<String, dynamic>.from(p['parts'] as Map) : <String, dynamic>{};
    num part(String k) => num.tryParse('${parts[k]}') ?? 0;
    final at = _t(o['closed_at']);
    final times = <(String, DateTime?)>[
      ('قبلت الطلب', _t(o['courier_assigned_at'])),
      ('وصلت للتاجر', _t(o['arrived_store_at'])),
      ('استلمت الطلب', _t(o['pickup_verified_at'])),
      ('وصلت للعميل', _t(o['arrived_customer_at'])),
      ('انتهى الطلب', at),
    ].where((e) => e.$2 != null).toList();
    return Scaffold(
      appBar: AppBar(toolbarHeight: 44, title: Text('طلب رقم ${o['order_number']}', style: const TextStyle(fontSize: 16))),
      body: ListView(padding: const EdgeInsets.all(10), children: [
        block([
          Text('${o['store_name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Row(children: [
            Expanded(child: Text(at == null ? '' : _day(at), style: const TextStyle(fontSize: 14, color: kMuted))),
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
          ]),
        ]),
        const SizedBox(height: 8),
        block([
          line('أجرك', money(o['courier_fee']), bold: true),
          if (part('pickup_fee') > 0) line('رسوم الاستلام', money(part('pickup_fee'))),
          if (part('pickup_distance') > 0) line('مسافة الاستلام', money(part('pickup_distance'))),
          if (part('delivery_fee') > 0) line('رسوم التوصيل', money(part('delivery_fee'))),
          if (part('delivery_distance') > 0) line('مسافة التوصيل', money(part('delivery_distance'))),
          if (part('return_distance') > 0) line('مسافة الإرجاع', money(part('return_distance'))),
        ], bg: kBrandTint),
        if (times.isNotEmpty) ...[
          const SizedBox(height: 8),
          block([for (final e in times) line(e.$1, _hm(e.$2!))]),
        ],
        const SizedBox(height: 8),
        block([
          line('رقم الطلب', '${o['order_number']}'),
          line('الدفع', o['payment_method'] == 'cash' ? 'كاش' : 'مدفوع'),
        ]),
      ]),
    );
  }
}
