import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../screens/activate.dart';

/// مفتاح الملاح: التنقل من غير BuildContext. ملف واحد للتنقل زي الأدمن.
final navKey = GlobalKey<NavigatorState>();

/// الرجوع لشاشة التفعيل بعد ما الجلسة تخلص، مع رسالة.
void goToActivateWithNotice() {
  final nav = navKey.currentState;
  if (nav == null) return;
  nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const ActivateScreen()), (_) => false);
  final ctx = navKey.currentContext;
  if (ctx != null) {
    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text(kSessionEnded)));
  }
}
