import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';

// Support screen (headset icon): talk to support, report an order problem, customer not answering / refused.
// Pops with 'problem' or 'fail'; the home screen runs the same server flow as before.
class SupportScreen extends StatelessWidget {
  final String whatsapp;
  final bool hasOrder;
  final bool pickedUp;
  final dynamic orderNumber;
  const SupportScreen({super.key, required this.whatsapp, required this.hasOrder, required this.pickedUp, this.orderNumber});

  Widget tile(BuildContext c, IconData icon, Color color, String title, String sub, VoidCallback? onTap) => Card(
        child: ListTile(
          leading: Icon(icon, color: onTap == null ? Colors.grey : color, size: 30),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(sub),
          onTap: onTap,
          enabled: onTap != null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الدعم')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        tile(
            context,
            Icons.chat_outlined,
            kBrand,
            'كلّم الدعم',
            whatsapp.isEmpty ? 'رقم الدعم مش متسجّل' : 'واتساب مع الأدمن',
            whatsapp.isEmpty ? null : () => launchUrl(Uri.parse('https://wa.me/$whatsapp'), mode: LaunchMode.externalApplication)),
        const SizedBox(height: 4),
        if (hasOrder) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('طلب #${orderNumber ?? ''}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800))),
        tile(context, Icons.report_problem_outlined, Colors.orange.shade800, 'مشكلة في الطلب', hasOrder ? 'الأدمن يتبلّغ ويتصرف' : 'مفيش طلب حالي',
            hasOrder ? () => Navigator.pop(context, 'problem') : null),
        tile(context, Icons.person_off_outlined, Colors.red, 'العميل مبيردش / رفض الاستلام', pickedUp ? 'تسجّل فشل الطلب وترجّعه للمتجر' : 'بعد ما تستلم الطلب من المتجر',
            pickedUp ? () => Navigator.pop(context, 'fail') : null),
      ]),
    );
  }
}
