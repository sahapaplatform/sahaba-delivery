import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/network/api.dart';
import '../core/network/api_error.dart';
import '../core/push/push_service.dart';
import '../core/realtime/realtime_feed.dart';
import '../core/theme/app_colors.dart';
import 'activate.dart';
import 'history.dart';
import 'order_panel.dart';
import 'support.dart';

String money(dynamic v) {
  var n = num.tryParse('$v') ?? 0;
  if (n == 0) n = 0; // avoid "-0"
  final s = n.toStringAsFixed(2);
  return '${s.endsWith('.00') ? s.substring(0, s.length - 3) : s} ج';
}

// Current position, or null when permission/GPS is not available.
Future<Position?> currentPosition() async {
  try {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
    try {
      return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
    } catch (_) {
      // دقة عالية جوه مبنى أو تحت سقف كتير بتفشل. بنجرب دقة متوسطة، وبعدها آخر موقع معروف،
      // عشان المندوب مايتقفلش عليه الطلبات بسبب قراية GPS واحدة فشلت.
      try {
        return await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)));
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
    }
  } catch (_) {
    return null;
  }
}

/// بيرجع true بس لو الموقع اتسجل على السيرفر فعلًا.
Future<bool> sendLocation() async {
  final p = await currentPosition();
  if (p == null) return false;
  try {
    await Api.call('POST', 'courier/location', body: {'lat': p.latitude, 'lng': p.longitude, 'accuracy': p.accuracy});
    return true;
  } catch (_) {
    return false;
  }
}

class HomeScreen extends StatefulWidget {
  // Only for screenshot previews: a fixed `me` answer, no server calls, no timers.
  final Map<String, dynamic>? previewMe;
  const HomeScreen({super.key, this.previewMe});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final panelKey = GlobalKey<OrderPanelState>();

  // Headset: one support screen (WhatsApp, order problem, customer not answering). Same server calls as before.
  Future<void> supportMenu() async {
    final m = me;
    final o = m?['order'] as Map?;
    final act = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => SupportScreen(
        whatsapp: '${m?['support_whatsapp'] ?? ''}',
        hasOrder: o != null && o['courier_failed_at'] == null,
        pickedUp: o != null && o['pickup_verified_at'] != null && o['courier_failed_at'] == null,
        failPending: o != null && o['fail_pending'] == true,
        orderNumber: o?['order_number'],
      ),
    ));
    if (!mounted) return;
    if (act == 'problem') panelKey.currentState?.storeProblem();
    if (act == 'fail') panelKey.currentState?.fail();
  }

  Map<String, dynamic>? me;
  bool _loading = false;
  final DateTime _startedAt = DateTime.now();
  String? error;
  // متاح على السيرفر بس الموقع مش شغال: بنفضل متاح ونحذّر بدل ما نصفّر الحالة.
  bool locWarn = false;
  Timer? poll, locTimer, tick;
  StreamSubscription? sub;
  RealtimeFeed? rt;
  Duration skew = Duration.zero; // server clock minus phone clock
  int? ringingFor; // offer expiry (ms) the alarm was started for
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.previewMe != null) {
      me = widget.previewMe;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    sub = offerEvents.stream.listen((_) => load());
    // تحديث لحظى من السيرفر: عروضى وطلباتى بس (RLS على order_events).
    // لو فشل أى جزء منه، السؤال البطيء (٦٠ ثانية على أندرويد) شغال زى ما هو.
    rt = RealtimeFeed(
        path: 'courier/realtime',
        token: () => Api.token,
        prefKey: 'rt_refresh',
        onChange: () => load());
    rt!.start();
    load();
    startPolling();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && me?['offer'] != null) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    locTimer?.cancel();
    keepAlive?.cancel();
    tick?.cancel();
    sub?.cancel();
    rt?.stop();
    super.dispose();
  }

  void startPolling() {
    poll?.cancel();
    // أندرويد: العرض/الحالة بيوصلوا لحظتها من الـFCM (offerEvents فوق)، فالدورة دى أمان بس كل دقيقة.
    // الويب: مفيش push، فبيفضل ٤ ثوانى زى ما هو.
    // أول ٣٠ ثانية بعد فتح الشاشة بنجرّب كل ٣ ثوانى: لو أول نداء فشل، المندوب مايقعدش يستنى
    // دقيقة كاملة على أندرويد وهو شايف الشاشة فاضية.
    void schedule() {
      final first = DateTime.now().difference(_startedAt) < const Duration(seconds: 30);
      final secs = first ? 3 : (kIsWeb ? 4 : 60);
      poll = Timer(Duration(seconds: secs), () {
        load();
        schedule();
      });
    }
    schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      rt?.wake();
      load();
      startPolling();
    } else {
      poll?.cancel(); // offers arrive by push while the app is in the background
    }
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    try {
      final j = await Api.call('GET', 'courier/me') as Map<String, dynamic>;
      final st = DateTime.tryParse('${j['server_time']}');
      if (st != null) skew = st.difference(DateTime.now());
      if (!mounted) return;
      setState(() {
        me = j;
        error = null;
      });
      // pay_store_<id> ليه لازمة بس وهو معاه الطلب. أول ما الطلب يختفى من courier/me
      // (اتسلّم أو اتلغى أو رجع) بنمسح المبلغ المحفوظ من الجهاز.
      await prunePayStore((j['order'] as Map?)?['id']?.toString());
      syncLocationTimer();
      syncAlarm();
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      _loading = false;
    }
  }

  // Foreground safety net: if an offer is open and no alarm is ringing for it
  // (push did not arrive), ring now. When no offer is open, make sure it is silent.
  void syncAlarm() {
    final offer = me?['offer'];
    if (offer == null) {
      if (ringingFor != null) {
        ringingFor = null;
        stopOfferAlarm();
      }
      return;
    }
    final exp = DateTime.parse('${offer['offer_expires_at']}').millisecondsSinceEpoch;
    if (ringingFor != exp) {
      ringingFor = exp;
      ringOffer({
        'expires_ms': '${exp - skew.inMilliseconds}',
        'order_id': offer['id'],
        'title': 'طلب جديد #${offer['order_number']}',
        'body': 'الإجمالي ${offer['total']} ج',
      });
    }
  }

  // While an order is open: report every courier.location_seconds (admin setting, battery friendly).
  // Otherwise only every 5 minutes while available, so dispatch still knows roughly where he is.
  int locEvery = 0;
  // Android: a foreground-service location stream keeps the app alive (and reporting) with the screen off.
  StreamSubscription<Position>? keepAlive;
  String keepKey = '';
  void syncKeepAlive(bool on, bool hasOrder, int secs) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final key = on ? '$hasOrder' : '';
    if (key == keepKey) return;
    keepKey = key;
    keepAlive?.cancel();
    keepAlive = null;
    if (!on) return;
    keepAlive = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.medium,
        intervalDuration: Duration(seconds: secs),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'مندوب سحابة',
          notificationText: hasOrder ? 'في طلب شغال، الموقع شغال' : 'متاح لاستلام الطلبات',
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
    ).listen((_) {}, onError: (_) {});
  }

  void syncLocationTimer() {
    final hasOrder = me?['order'] != null;
    final on = hasOrder || me?['courier']?['is_available'] == true;
    syncKeepAlive(on, hasOrder, (int.tryParse('${me?['location_seconds']}') ?? 45).clamp(15, 300));
    final secs = hasOrder ? (int.tryParse('${me?['location_seconds']}') ?? 45).clamp(15, 300) : 300;
    if (!on) {
      locTimer?.cancel();
      locTimer = null;
      locEvery = 0;
    } else if (locTimer == null || locEvery != secs) {
      locTimer?.cancel();
      locEvery = secs;
      locTimer = Timer.periodic(Duration(seconds: secs), (_) async {
        final ok = await sendLocation();
        if (mounted && locWarn && ok) setState(() => locWarn = false);
      });
      if (hasOrder) sendLocation();
    }
  }

  void toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> toggle(bool v) async {
    setState(() => busy = true);
    try {
      // الحالة بتتكتب على السيرفر الأول: السويتش لازم يفضل زي ما المندوب ظبطه بعد أى تحديث،
      // والموقع مش شرط لكتابة الحالة. التوزيع لوحده هو اللي بيشترط موقع حديث.
      await Api.call('POST', 'courier/available', body: {'available': v});
      if (v) {
        final ok = await sendLocation();
        if (!ok) {
          if (mounted) setState(() => locWarn = true);
          toast('سجلناك متاح، بس الموقع مش شغال — مش هيوصلك طلبات لحد ما تفعّل إذن الموقع.');
        } else if (mounted) {
          setState(() => locWarn = false);
        }
      } else if (mounted) {
        setState(() => locWarn = false);
      }
      await load();
    } catch (e) {
      toast(errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> offerAction(String action) async {
    final offer = me?['offer'];
    if (offer == null) return;
    setState(() => busy = true);
    try {
      await stopOfferAlarm();
      ringingFor = null;
      await Api.call('POST', 'courier/orders/${offer['id']}/$action', body: {});
      if (action == 'accept') await sendLocation();
      await load();
    } catch (e) {
      toast(errText(e));
      await load();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لأ')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('خروج')),
        ],
      ),
    );
    if (ok != true) return;
    await unregisterPushToken();
    await Api.forceLogout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const ActivateScreen()), (_) => false);
    }
  }

  int tab = 0;

  Widget head(String s) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Text(s, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kMuted)),
      );

  // Tab 1: availability switch, then the open offer / current order.
  List<Widget> homeTab(Map<String, dynamic> m) {
    return [
      if (m['offer'] != null) ...[head('عرض طلب'), offerCard(Map<String, dynamic>.from(m['offer'] as Map))],
      if (m['order'] != null) ...[
        OrderPanel(key: panelKey, order: Map<String, dynamic>.from(m['order'] as Map), onChanged: load),
      ],
      if (m['offer'] == null && m['order'] == null)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: Text('مفيش طلبات دلوقتي', style: TextStyle(color: kMuted, fontSize: 16))),
        ),
    ];
  }

  // Tab 2: the three boxes and the net, nothing else.
  List<Widget> walletTab(Map<String, dynamic> m) => [
        head('حسابك مع سحابة'),
        BalanceBoxes(Map<String, dynamic>.from(m['balance'] as Map), parts: (m['pay_parts_recent'] is Map) ? Map<String, dynamic>.from(m['pay_parts_recent'] as Map) : null),
        head('طلباتك السابقة'),
        OrderHistory(preview: widget.previewMe?['history'] as List?),
      ];

  // Tab 3: who is logged in, and logout.
  List<Widget> accountTab(Map<String, dynamic> m) => [
        head('حسابي'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text('${m['courier']['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: m['courier']['number'] == null ? null : Text('رقم المندوب: #${m['courier']['number']}'),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
            onTap: logout,
          ),
        ),
      ];

  // Availability lives in the app bar. It is locked while an offer or an order is open.
  Widget availabilitySwitch(Map<String, dynamic> m) {
    final available = m['courier']?['is_available'] == true;
    final locked = busy || m['order'] != null || m['offer'] != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: !locked || busy
          ? null
          : () {
              final sm = ScaffoldMessenger.of(context);
              sm.hideCurrentSnackBar();
              sm.showSnackBar(const SnackBar(content: Text('مينفعش تغيّر حالتك وانت معاك طلب')));
            },
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(available ? 'متاح' : 'مش متاح', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: available ? kBrand : kMuted)),
        Transform.scale(scale: 0.75, child: Switch(value: available, onChanged: locked ? null : toggle)),
      ]),
    );
  }

  Widget locationBanner() => Container(
        width: double.infinity,
        color: const Color(0xFFFFF4E5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          const Icon(Icons.location_off, size: 18, color: Color(0xFFB26A00)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('انت متاح، بس الموقع مش شغال — مش هيوصلك طلبات لحد ما تفعّل إذن الموقع.',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A5200), fontWeight: FontWeight.w700)),
          ),
          TextButton(onPressed: busy ? null : () => toggle(true), child: const Text('حاول تاني', style: TextStyle(fontSize: 12))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final m = me;
    const titles = ['الرئيسية', 'المحفظة', 'حسابي'];
    return Scaffold(
      appBar: AppBar(
          toolbarHeight: 44,
          actions: [
            if (m != null && tab == 0) availabilitySwitch(m),
            if (m != null)
              IconButton(
                  tooltip: 'الدعم',
                  visualDensity: VisualDensity.compact,
                  iconSize: 22,
                  icon: const Icon(Icons.headset_mic_outlined),
                  onPressed: supportMenu),
            const SizedBox(width: 4),
          ],
          title: m == null
              ? const Text('مندوب سحابة')
              : tab == 0 && m['courier']['number'] != null
                  ? Row(children: [
                      Text(titles[tab], style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Flexible(child: Text('#${m['courier']['number']}  ${m['courier']['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kMuted))),
                    ])
                  : Text(titles[tab], style: const TextStyle(fontSize: 16))),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.two_wheeler_outlined), selectedIcon: Icon(Icons.two_wheeler), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'المحفظة'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
      body: m == null
          ? Center(
              child: error != null
                  ? Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(error!),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: load, child: const Text('حاول تاني')),
                    ])
                  : const Column(mainAxisSize: MainAxisSize.min, children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('بيحاول يتصل…', style: TextStyle(color: kMuted)),
                    ]),
            )
          : Column(children: [
              if (tab == 0 && m['courier']?['is_available'] == true && (locWarn || m['courier']?['location_ok'] == false)) locationBanner(),
              Expanded(child: (tab == 0 && m['order'] != null && m['offer'] == null)
              // A current order fills the screen: no list, no scrolling.
              ? Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    if (error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
                    Expanded(child: OrderPanel(key: panelKey, order: Map<String, dynamic>.from(m['order'] as Map), onChanged: load)),
                  ]),
                )
              : RefreshIndicator(
              onRefresh: load,
              child: ListView(padding: const EdgeInsets.all(10), children: [
                if (error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
                ...switch (tab) { 0 => homeTab(m), 1 => walletTab(m), _ => accountTab(m) },
              ]),
            )),
          ]),
    );
  }

  Widget offerCard(Map<String, dynamic> o) {
    final exp = DateTime.parse('${o['offer_expires_at']}');
    final now = DateTime.now().add(skew);
    final left = exp.difference(now).inSeconds.clamp(0, 99999);
    final mm = (left ~/ 60).toString();
    final ss = (left % 60).toString().padLeft(2, '0');
    return Card(
      color: kBrandTint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kBrand, width: 1.5)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('طلب جديد #${o['order_number']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
            Text('$mm:$ss', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kBrand)),
          ]),
          const SizedBox(height: 8),
          Text('من التاجر: ${o['store_name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          if ('${o['store_address'] ?? ''}'.isNotEmpty) Text('${o['store_address']}', style: const TextStyle(color: kMuted)),
          const SizedBox(height: 6),
          Text('مسافة التوصيل: ${o['delivery_distance_km'] ?? '-'} كم'),
          Text('إجمالي الطلب: ${money(o['total'])} · ${o['payment_method'] == 'cash' ? 'كاش' : 'مدفوع'}'),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              flex: 2,
              child: SizedBox(height: 48, child: FilledButton(onPressed: busy || left == 0 ? null : () => offerAction('accept'), child: const Text('قبول', style: TextStyle(fontSize: 15)))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(height: 48, child: OutlinedButton(onPressed: busy || left == 0 ? null : () => offerAction('decline'), child: const Text('رفض', style: TextStyle(fontSize: 15)))),
            ),
          ]),
        ]),
      ),
    );
  }
}

// Three boxes (order money / Sahaba fee / courier pay) and the net.
class BalanceBoxes extends StatelessWidget {
  final Map<String, dynamic> b;
  // مكونات أجر آخر ٥ طلبات من السيرفر (pay_parts_recent) — مش تفصيل وهمي للرصيد.
  final Map<String, dynamic>? parts;
  const BalanceBoxes(this.b, {this.parts, super.key});

  Widget box(String label, dynamic v) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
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
    final line = net == 0 ? 'متصفّي' : (net > 0 ? 'معاك لسحابة ${money(net)}' : 'سحابة مدينة لك ${money(-net)}');
    return Column(children: [
      Row(children: [
        box('فلوس الطلب', b['order_money']),
        const SizedBox(width: 8),
        box('رسوم سحابة', b['sahaba_fee']),
        const SizedBox(width: 8),
        box('أجرك', (num.tryParse('${b['courier_pay']}') ?? 0).abs()),
      ]),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: kBrandTint, borderRadius: BorderRadius.circular(12)),
        child: Text('الصافي: $line', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      if (parts != null && (num.tryParse('${parts!['n']}') ?? 0) > 0) ...[
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مكونات أجر آخر ${parts!['n']} طلب', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 6),
            Text('مسافة الاستلام: ${money(parts!['pickup_distance'])}', style: const TextStyle(fontSize: 13)),
            Text('الاستلام: ${money(parts!['pickup_fee'])}', style: const TextStyle(fontSize: 13)),
            Text('مسافة التسليم: ${money(parts!['delivery_distance'])}', style: const TextStyle(fontSize: 13)),
            Text('التسليم: ${money(parts!['delivery_fee'])}', style: const TextStyle(fontSize: 13)),
            Text('الإجمالي: ${money(parts!['total'])}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          ]),
        ),
      ],
    ]);
  }
}
