/// روابط الخروج للتطبيقات التانية في مكان واحد. السلاسل مش بتتكتب جوه الشاشات.
library;

import 'package:url_launcher/url_launcher.dart';

/// اتجاهات جوجل ماب للعميل/التاجر.
String mapsDirectionsUrl(num lat, num lng) =>
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving';

/// فتح الاتصال برقم. بيسيب الأرقام والـ+ بس.
String telUrl(String phone) => 'tel:${phone.replaceAll(RegExp(r'[^0-9+]'), '')}';

/// محادثة واتساب مع رقم الدعم اللي جاي من السيرفر.
String whatsappUrl(String number) => 'https://wa.me/$number';

/// فتح اتجاهات جوجل ماب لمكان. مش بيعمل حاجة لو الإحداثيات مش أرقام.
Future<void> openMapsDirections(dynamic lat, dynamic lng) async {
  final la = num.tryParse('$lat'), ln = num.tryParse('$lng');
  if (la == null || ln == null) return;
  await launchUrl(Uri.parse(mapsDirectionsUrl(la, ln)), mode: LaunchMode.externalApplication);
}

/// فتح الاتصال برقم. مش بيعمل حاجة لو الرقم فاضي.
Future<void> openDialer(dynamic phone) async {
  final p = '${phone ?? ''}'.replaceAll(RegExp(r'[^0-9+]'), '');
  if (p.isEmpty) return;
  await launchUrl(Uri.parse('tel:$p'));
}
