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
  runApp(const CourierApp());
  // أول فريم مش بيستنى فايربيز.
  unawaited(() async {
    try {
      await setupPush();
      if (Api.token != null) await registerPushToken();
    } catch (_) {}
  }());
}
