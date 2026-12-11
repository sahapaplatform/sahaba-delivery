import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../network/api.dart';

final offerEvents = StreamController<void>.broadcast();
final notifications = FlutterLocalNotificationsPlugin();

const offerNotifId = 7001;

const offerChannel = AndroidNotificationChannel(
  'offer_alarm',
  'عروض الطلبات',
  description: 'رنين متواصل لحد ما تقبل أو ترفض أو العرض يخلص',
  importance: Importance.max,
  playSound: true,
  sound: RawResourceAndroidNotificationSound('order_alarm'),
  enableVibration: true,
  audioAttributesUsage: AudioAttributesUsage.alarm,
);

// The sound loops (FLAG_INSISTENT) for as long as the notification exists.
// timeoutAfter removes it exactly when the offer window ends, so the ring
// stops by itself even if the app is closed.
NotificationDetails offerDetails(int expiresMs) {
  final left = expiresMs - DateTime.now().millisecondsSinceEpoch;
  return NotificationDetails(
    android: AndroidNotificationDetails(
      offerChannel.id,
      offerChannel.name,
      channelDescription: offerChannel.description,
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('order_alarm'),
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      ongoing: true,
      autoCancel: false,
      timeoutAfter: left < 1000 ? 1000 : left,
      additionalFlags: Int32List.fromList([4]),
    ),
  );
}

Future<void> ringOffer(Map<String, dynamic> d) async {
  if (kIsWeb) return; // web preview: no ringing
  final exp = int.tryParse('${d['expires_ms']}') ?? 0;
  if (exp <= DateTime.now().millisecondsSinceEpoch) return; // already over
  await notifications.show(offerNotifId, d['title'] ?? 'طلب جديد', d['body'] ?? 'وصلك عرض طلب جديد',
      offerDetails(exp), payload: '${d['order_id'] ?? ''}');
}

Future<void> stopOfferAlarm() async {
  if (kIsWeb) return;
  await notifications.cancel(offerNotifId);
}

@pragma('vm:entry-point')
Future<void> fcmBackgroundHandler(RemoteMessage m) async {
  await Firebase.initializeApp();
  if (m.data['type'] != 'courier_offer') return;
  await notifications.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  await ringOffer(m.data);
}

Future<void> setupPush() async {
  if (kIsWeb) return; // web preview: no push
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(fcmBackgroundHandler);
  await notifications.initialize(
    const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    // Opening the notification silences it; the offer card in the app takes over.
    onDidReceiveNotificationResponse: (_) {
      stopOfferAlarm();
      offerEvents.add(null);
    },
  );
  final android = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await android?.deleteNotificationChannel(offerChannel.id);
  await android?.createNotificationChannel(offerChannel);
  // channel used by plain admin notifications (order assigned / taken back)
  await android?.createNotificationChannel(const AndroidNotificationChannel('orders_alarm', 'تنبيهات الطلبات', importance: Importance.high));
  FirebaseMessaging.onMessage.listen((m) async {
    if (m.data['type'] == 'courier_offer') await ringOffer(m.data);
    offerEvents.add(null);
  });
  FirebaseMessaging.onMessageOpenedApp.listen((_) => offerEvents.add(null));
}

Future<void> askNotificationPermissions() async {
  if (kIsWeb) return;
  final android = notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await android?.requestNotificationsPermission();
  await android?.requestFullScreenIntentPermission();
}

bool _hooked = false;

// Retries with backoff so one flaky connection does not leave the phone unregistered.
Future<void> registerPushToken() async {
  if (kIsWeb) return;
  for (final wait in const [0, 3, 10, 30]) {
    if (wait > 0) await Future<void>.delayed(Duration(seconds: wait));
    try {
      final t = await FirebaseMessaging.instance.getToken();
      if (t == null) continue;
      await sendPushToken(t);
      if (!_hooked) {
        _hooked = true;
        FirebaseMessaging.instance.onTokenRefresh.listen(sendPushToken);
      }
      return;
    } catch (_) {}
  }
}

/// بيسجّل توكن الإشعارات مع السيرفر، بإعادة محاولة قصيرة لو الشبكة وقعت.
///
/// قبل كده مستمع onTokenRefresh كان بيبعت النداء من غير انتظار ولا التقاط خطأ:
/// أول فشل شبكة كان بيضيع التوكن الجديد لحد فتح التطبيق الجاي، والمندوب يفضل
/// «متاح» من غير ما العروض توصله وهو مش عارف ليه.
Future<void> sendPushToken(String t) async {
  for (final wait in const [0, 5, 20]) {
    if (wait > 0) await Future<void>.delayed(Duration(seconds: wait));
    try {
      await Api.call('POST', 'courier/push-token', body: {'fcm_token': t});
      return;
    } catch (_) {}
  }
}

Future<void> unregisterPushToken() async {
  if (kIsWeb) return;
  try {
    await Api.call('DELETE', 'courier/push-token', body: {});
  } catch (_) {}
}
