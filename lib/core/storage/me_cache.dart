import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// آخر رد ناجح من `courier/me` على الجهاز.
///
/// الغرض: أول فتحة بعد أول مرة تعرض آخر بيانات معروفة بدل شاشة انتظار، والشاشة
/// بتتحدّث في الخلفية. الكاش **مربوط بالمندوب**: لو التوكن بتاع مندوب تاني، أو
/// محتواه مش مطابق، الكاش بيترمي ومش بيتعرضش. وبيتمسح مع الخروج.
const _kCourier = 'me_cache_courier';
const _kJson = 'me_cache_json';
const _kAt = 'me_cache_at';

/// id المندوب من التوكن (JWT) — بيتقارن بالكاش قبل أي عرض.
String? courierIdFromToken(String? token) {
  if (token == null) return null;
  final parts = token.split('.');
  if (parts.length < 2) return null;
  try {
    final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final j = jsonDecode(payload);
    return j is Map ? j['sub']?.toString() : null;
  } catch (_) {
    return null;
  }
}

/// بيحفظ رد `/me` مع id صاحبه. لو الرد مش فيه courier.id مابيحفظش حاجة.
Future<void> saveMeCache(Map<String, dynamic> me) async {
  final id = (me['courier'] as Map?)?['id']?.toString();
  if (id == null || id.isEmpty) return;
  try {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kCourier, id);
    await sp.setString(_kJson, jsonEncode(me));
    await sp.setString(_kAt, DateTime.now().toIso8601String());
  } catch (_) {
    // الكاش تحسين أداء بس: أي فشل في الكتابة مابيوقفش حاجة.
  }
}

/// بيرجّع آخر رد **لو** بتاع نفس المندوب اللي التوكن بتاعه معانا.
Future<Map<String, dynamic>?> readMeCache({required String? courierId}) async {
  final want = courierId;
  if (want == null) return null;
  try {
    final sp = await SharedPreferences.getInstance();
    if (sp.getString(_kCourier) != want) return null;
    final raw = sp.getString(_kJson);
    if (raw == null || raw.isEmpty) return null;
    final j = jsonDecode(raw);
    if (j is! Map) return null;
    final me = Map<String, dynamic>.from(j);
    if ((me['courier'] as Map?)?['id']?.toString() != want) return null;
    return me;
  } catch (_) {
    return null;
  }
}

/// وقت آخر تحديث محفوظ (للعرض «آخر تحديث …»)، أو null.
Future<DateTime?> readMeCacheAt() async {
  try {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kAt);
    return raw == null ? null : DateTime.tryParse(raw);
  } catch (_) {
    return null;
  }
}

Future<void> clearMeCache() async {
  try {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kCourier);
    await sp.remove(_kJson);
    await sp.remove(_kAt);
  } catch (_) {
    // تجاهل: مفيش حاجة تتصلح لو المسح فشل.
  }
}
