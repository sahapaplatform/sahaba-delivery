import 'package:flutter/material.dart';

import '../features/history/presentation/order_details_page.dart';
import '../features/support/presentation/support_page.dart';

/// مفتاح الملاح للتطبيق كله (محتاجينه من غير BuildContext).
final navKey = GlobalKey<NavigatorState>();

/// شاشة الدعم. بترجع 'problem' أو 'fail'.
Future<String?> openSupport(
  BuildContext context, {
  required String whatsapp,
  required bool hasOrder,
  required bool pickedUp,
  required bool failPending,
  required dynamic orderNumber,
}) =>
    Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => SupportPage(
        whatsapp: whatsapp,
        hasOrder: hasOrder,
        pickedUp: pickedUp,
        failPending: failPending,
        orderNumber: orderNumber,
      ),
    ));

/// تفاصيل طلب قديم.
Future<void> openOrderDetails(BuildContext context, Map<String, dynamic> order) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderDetailsPage(order)));
