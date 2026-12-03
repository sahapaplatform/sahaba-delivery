import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'gate.dart';
import 'push.dart';
import 'screens/activate.dart';
import 'screens/home.dart';
import 'theme.dart';
import 'viewport_stub.dart' if (dart.library.js_interop) 'viewport_web.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  lockViewport();
  FlutterError.onError = (d) => debugPrint('flutter error: ${d.exceptionAsString()}');
  final prefs = await SharedPreferences.getInstance();
  Api.token = prefs.getString('token');
  runApp(const CourierApp());
  // The first frame must not wait for Firebase.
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
      title: 'مندوب سحابة',
      locale: const Locale('ar'),
      builder: (ctx, child) => Directionality(textDirection: TextDirection.rtl, child: PermissionGate(child: child!)),
      theme: buildAppTheme(),
      home: Api.token != null ? const HomeScreen() : const ActivateScreen(),
    );
  }
}
