import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/links.dart';
import '../core/theme/app_colors.dart';

// Support screen (headset icon): talk to support, report an order problem, customer not answering / refused.
// Pops with 'problem' or 'fail'; the home screen runs the same server flow as before.
class SupportScreen extends StatelessWidget {
  final String whatsapp;
  final bool hasOrder;
  final bool pickedUp;
  final bool failPending;
  final dynamic orderNumber;
  const SupportScreen({super.key, required this.whatsapp, required this.hasOrder, required this.pickedUp, this.failPending = false, this.orderNumber});

  // On the web a new window opened after the tap can be blocked by the browser, so the web build opens WhatsApp in the same tab.
  // If it still fails, show the number.
  Future<void> openWhatsapp(BuildContext context) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(whatsappUrl(whatsapp)),
          mode: LaunchMode.externalApplication, webOnlyWindowName: kIsWeb ? '_self' : null);
    } catch (_) {}
    if (!ok && context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('واتساب مفتحش'),
          content: SelectableText('كلّم الدعم على الرقم: +$whatsapp', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
        ),
      );
    }
  }

  Widget tile(BuildContext c, IconData icon, Color color, String title, String sub, VoidCallback? onTap) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          leading: Icon(icon, color: onTap == null ? Colors.grey : color, size: 32),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          subtitle: Text(sub),
          onTap: onTap,
          enabled: onTap != null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الدعم')),
      body: ListView(padding: const EdgeInsets.all(10), children: [
        tile(
            context,
            Icons.chat_outlined,
            kBrand,
            'كلّم الدعم',
            whatsapp.isEmpty ? 'رقم الدعم مش متسجّل' : 'واتساب مع الدعم',
            whatsapp.isEmpty ? null : () => openWhatsapp(context)),
        const SizedBox(height: 4),
        if (hasOrder) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('طلب #${orderNumber ?? ''}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800))),
        tile(context, Icons.report_problem_outlined, Colors.orange.shade800, 'مشكلة في الطلب', hasOrder ? 'الدعم يتبلّغ ويتصرف' : 'مفيش طلب حالي',
            hasOrder ? () => Navigator.pop(context, 'problem') : null),
        tile(context, Icons.person_off_outlined, Colors.red, 'العميل مبيردش / رفض الاستلام', failPending ? 'مستني موافقة الدعم' : (pickedUp ? 'تبعت طلب فشل للدعم' : 'بعد ما تستلم الطلب من التاجر'),
            pickedUp && !failPending ? () => Navigator.pop(context, 'fail') : null),
      ]),
    );
  }
}
