import 'dart:async';

import 'package:flutter/material.dart';

import 'app/navigation.dart';
import 'app/theme.dart';
import 'core/constants/app_strings.dart';
import 'core/network/api.dart';
import 'core/permissions/permission_gate.dart';
import 'core/platform/viewport_stub.dart' if (dart.library.js_interop) 'core/platform/viewport_web.dart';
import 'core/push/push_service.dart';
import 'core/storage/secure_store.dart';
import 'screens/activate.dart';
import 'screens/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  lockViewport();
  FlutterError.onError = (d) => debugPrint('flutter error: ${d.exceptionAsString()}');
  await SecureStore.migrateFromPrefs();
  Api.token = await SecureStore.readToken();
  // الجلسة لما تخلص: main هو اللي بيربط الرجوع لشاشة التفعيل، مش طبقة الاتصال.
  Api.onSignedOut = goToActivateWithNotice;
  runApp(const CourierApp());
  // أول فريم مش بيستنى فايربيز.
  unawaited(() async {
    try {
      await setupPush();
      if (Api.token != null) await registerPushToken();
    } catch (_) {}
  }());
}

class CourierApp extends StatelessWidget {
  const CourierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      title: kAppName,
      locale: const Locale('ar'),
      builder: (ctx, child) => Directionality(textDirection: TextDirection.rtl, child: PermissionGate(child: child!)),
      theme: buildAppTheme(),
      home: Api.token != null ? const HomeScreen() : const ActivateScreen(),
    );
  }
}
