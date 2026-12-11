import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../push/push_service.dart';

/// Mandatory rules: the app is unusable (blocking screen, no way past) unless
/// notifications, GPS, "always" location and battery exemption are all on.
/// Re-checked every few seconds and when the app comes back to the front, so
/// turning one off later blocks the app again. Not applied on the web preview.
class PermissionGate extends StatefulWidget {
  final Widget child;
  const PermissionGate({super.key, required this.child});
  @override
  State<PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends State<PermissionGate> with WidgetsBindingObserver {
  bool checked = false;
  bool notif = true, gps = true, loc = true, batt = true;
  Timer? timer;
  bool asking = false;

  bool get ok => notif && gps && loc && batt;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) return;
    WidgetsBinding.instance.addObserver(this);
    check();
    // كل ١٥ ثانية بدل ٤: كل فحص ٤ نداءات صلاحيات على النظام، والفحص عند الرجوع
    // للمقدمة (didChangeAppLifecycleState) هو اللي بيغطي أغلب الحالات فعليًا.
    timer = Timer.periodic(const Duration(seconds: 15), (_) => check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) check();
  }

  Future<void> check() async {
    if (asking) return;
    try {
      var n = await Permission.notification.isGranted;
      // the offer alarm channel itself must not be switched off in system settings
      if (n && await offerChannelMuted()) n = false;
      final g = await Geolocator.isLocationServiceEnabled();
      final l = await Permission.locationAlways.isGranted;
      final b = await Permission.ignoreBatteryOptimizations.isGranted;
      if (!mounted) return;
      if (!checked || n != notif || g != gps || l != loc || b != batt) {
        setState(() {
          checked = true;
          notif = n;
          gps = g;
          loc = l;
          batt = b;
        });
      }
    } catch (_) {
      if (mounted && !checked) setState(() => checked = true);
    }
  }

  Future<void> fix() async {
    asking = true;
    try {
      if (!notif) {
        final r = await Permission.notification.request();
        if (!r.isGranted) {
          await openAppSettings();
        } else {
          // Android 14+: full-screen alert on the lock screen needs its own switch
          try {
            await notifications
                .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
                ?.requestFullScreenIntentPermission();
          } catch (_) {}
          // الإذن نفسه اتاخد. بنفتح إعدادات النظام بس لو قناة «عروض الطلبات»
          // نفسها مقفولة: قبل كده كنا بنفتحها على طول، فالمندوب كان بيتودّى
          // للإعدادات من غير سبب حتى بعد ما يسمح بالإشعارات.
          if (await offerChannelMuted()) await openAppSettings();
        }
      } else if (!gps) {
        await Geolocator.openLocationSettings();
      } else if (!loc) {
        var w = await Permission.locationWhenInUse.request();
        if (w.isGranted) {
          final a = await Permission.locationAlways.request();
          if (!a.isGranted) await openAppSettings();
        } else {
          await openAppSettings();
        }
      } else if (!batt) {
        final r = await Permission.ignoreBatteryOptimizations.request();
        if (!r.isGranted) await openAppSettings();
      }
    } finally {
      asking = false;
    }
    await check();
  }

  /// هل قناة «عروض الطلبات» نفسها مقفولة من إعدادات النظام؟
  /// إذن الإشعارات ممكن يكون مفتوح والقناة مكتومة، ودي الحالة اللي محتاجة
  /// إعدادات النظام — مش مجرد إن الإذن كان مقفول.
  Future<bool> offerChannelMuted() async {
    try {
      final android = notifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final chs = await android?.getNotificationChannels();
      for (final c in chs ?? <AndroidNotificationChannel>[]) {
        if (c.id == offerChannel.id && c.importance == Importance.none) return true;
      }
    } catch (_) {}
    return false;
  }

  Widget row(bool done, String title, String sub) => ListTile(
        leading: Icon(done ? Icons.check_circle : Icons.cancel, color: done ? Colors.green : Colors.red.shade700),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: done ? null : Text(sub),
      );

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return widget.child;
    final blocked = !(checked && ok);
    // same tree in both states, so the app underneath keeps its state while blocked
    return Stack(children: [
      Positioned.fill(child: Offstage(offstage: blocked, child: widget.child)),
      if (blocked)
        Positioned.fill(
        child: Material(
          color: Colors.white,
          child: SafeArea(
            child: !checked
                ? const Center(child: CircularProgressIndicator())
                : ListView(padding: const EdgeInsets.all(20), children: [
                    const SizedBox(height: 16),
                    const Icon(Icons.lock_outline, size: 56),
                    const SizedBox(height: 12),
                    const Text('لازم تفعّل الصلاحيات دي عشان التطبيق يشتغل',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text('عشان توصلك الطلبات ويرن التليفون حتى وهو مقفول، والدعم يتأكد من مكانك.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    row(notif, 'الإشعارات', 'شغّل الإشعارات للتطبيق (وقناة «عروض الطلبات»)'),
                    row(gps, 'خدمة الموقع (GPS)', 'شغّل الـGPS من إعدادات التليفون'),
                    row(loc, 'الموقع «طول الوقت»', 'اختار «السماح طول الوقت» عشان الموقع يشتغل والشاشة مقفولة'),
                    row(batt, 'من غير توفير بطارية', 'اسمح للتطبيق يشتغل في الخلفية من غير قيود البطارية'),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: fix, child: const Padding(padding: EdgeInsets.all(8), child: Text('تفعيل'))),
                  ]),
          ),
        ),
      ),
    ]);
  }
}
