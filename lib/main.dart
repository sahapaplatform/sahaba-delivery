import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/network/api.dart';
import 'core/platform/viewport_stub.dart' if (dart.library.js_interop) 'core/platform/viewport_web.dart';
import 'core/push/push_service.dart';
import 'core/storage/secure_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  lockViewport();
  FlutterError.onError = (d) => debugPrint('flutter error: ${d.exceptionAsString()}');
  await SecureStore.migrateFromPrefs();
  Api.token = await SecureStore.readToken();
  // مفيش توكن = الجلسة اتقفلت قبل كده. لو السبب محفوظ (جهاز تاني فتح الحساب)
  // بيتعرض على شاشة التفعيل بدل ما المندوب يلاقي شاشة فاضية من غير تفسير.
  if (Api.token == null) {
    Api.pendingSignOutReason = await SecureStore.readSignOutReason();
  }
  // تجديد بدري: كان التجديد بيحصل بعد أول 401 بس، فمندوب قفل التطبيق مدة كان بيرجع
  // يلاقي نفسه بره. التجديد هنا صامت ومابيسجّلش خروج لو فشل.
  unawaited(Api.refreshQuietly());
  runApp(CourierApp(initialNotice: Api.pendingSignOutReason));
  // أول فريم مش بيستنى فايربيز.
  unawaited(() async {
    try {
      await setupPush();
      if (Api.token != null) await registerPushToken();
    } catch (_) {}
  }());
}
