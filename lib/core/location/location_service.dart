import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geolocator/geolocator.dart';

import '../network/api.dart';

/// حدود النقطة الصالحة للإرسال (بند 9ace، 2026-12-10).
///
/// السيرفر بيحرس نفس الحدود (platform_settings: `courier.position_max_accuracy_m`
/// = 33 و`courier.position_max_age_seconds` = 171)، بس **مش بيبعتها للتطبيق في أي
/// رد** — لا /me ولا غيره. فدي النسخة الوحيدة في التطبيق، ولو السيرفر بدأ يبعتها
/// في رد (مثلاً /courier/me) تتقرا من الرد بدل الثابتين دول.
const kMaxFixAccuracyM = 33.0;
const kMaxFixAgeSeconds = 171;

/// سماحية الوقت المستقبلي: السيرفر بيرفض القراية اللي جاية من المستقبل بفارق
/// أكبر من ١٢٠ ثانية (ساعة الجهاز مظبوطة غلط). نفس القيمة هنا عشان النقطة
/// ماتتبعتش أصلاً بدل ما تترفض.
const kFutureFixToleranceSeconds = 120;

/// قراية موقع مع مصدرها. geolocator مش بيفرّق بين GPS والشبكة، فبنصنّف حسب
/// المسار اللي جابت القراية: قراية حية من الجهاز = gps، وآخر قراية محفوظة = network.
class DeviceFix {
  const DeviceFix(this.position, this.source);

  final Position position;
  final String source;
}

/// الموقع الحالي مع مصدره، أو null لو الصلاحية/الـGPS مش متاحة.
Future<DeviceFix?> currentFix() async {
  try {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied)
      p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever)
      return null;
    try {
      return DeviceFix(
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        ),
        'gps',
      );
    } catch (_) {
      // دقة عالية جوه مبنى أو تحت سقف كتير بتفشل. بنجرب دقة متوسطة، وبعدها آخر موقع معروف،
      // عشان المندوب مايتقفلش عليه الطلبات بسبب قراية GPS واحدة فشلت.
      try {
        return DeviceFix(
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 20),
            ),
          ),
          'gps',
        );
      } catch (_) {
        final last = await Geolocator.getLastKnownPosition();
        return last == null ? null : DeviceFix(last, 'network');
      }
    }
  } catch (_) {
    return null;
  }
}

/// الموقع الحالي، أو null لو الصلاحية/الـGPS مش متاحة.
Future<Position?> currentPosition() async => (await currentFix())?.position;

/// عيب في القراية يمنع إرسالها — أو null لو صالحة.
///
/// بنمنع النقطة محليًا قبل ما تروح للسيرفر: قراية دقتها أضعف من حد السيرفر، أو
/// وقتها قديم، أو جاية من المستقبل بفارق كبير، أو من غير دقة خالص. كده النقطة
/// الضايعة مش بتتحول لرفض متكرر ولا بتلوّث آخر موقع معتمد.
String? fixProblem({
  required double? accuracy,
  required DateTime? capturedAt,
  DateTime? now,
}) {
  if (accuracy == null || !accuracy.isFinite || accuracy <= 0) {
    return 'no_accuracy';
  }
  if (accuracy > kMaxFixAccuracyM) return 'poor_accuracy';
  if (capturedAt == null) return 'no_captured_at';
  final age = (now ?? DateTime.now())
      .toUtc()
      .difference(capturedAt.toUtc())
      .inSeconds;
  if (age > kMaxFixAgeSeconds) return 'stale_fix';
  if (age < -kFutureFixToleranceSeconds) return 'future_fix';
  return null;
}

/// جسم النقطة اللي بيتبعت لـ`/courier/location`: المكان، وقت التقاط الجهاز نفسه
/// (ISO UTC — مش وقت وصولها للسيرفر)، المصدر، والدقة.
Map<String, dynamic> locationPayload({
  required double lat,
  required double lng,
  required double? accuracy,
  required DateTime capturedAt,
  required String source,
}) => {
  'lat': lat,
  'lng': lng,
  'accuracy': accuracy,
  'captured_at': capturedAt.toUtc().toIso8601String(),
  'source': source,
};

/// نتيجة تسجيل الموقع على السيرفر.
///
/// السيرفر بيرد 200 حتى لما يرفض النقطة، وبيكتب الرفض في الجسم:
/// `{ok: false, error: "LOCATION_REJECTED", reason: "IMPLAUSIBLE_SPEED"}`.
/// قبل كده كنا بنعتبر أي رد 200 نجاح، فالمندوب كان فاكر إن موقعه اتسجل وآخر نقطة
/// على السيرفر تفضل قديمة — وكشف الوصول التلقائي مبيشتغلش.
enum LocationSend {
  /// النقطة اتسجلت فعلًا.
  sent,

  /// السيرفر رفض النقطة (سرعة مش معقولة أو دقة وحشة): لازم بلاغ وإعادة محاولة.
  rejected,

  /// مفيش قراية GPS أو الشبكة وقعت.
  unavailable,

  /// القراية موجودة بس مش صالحة للإرسال (دقة أضعف من حد السيرفر، أو وقتها قديم
  /// أو مستقبلي). مش بنبعتها أصلاً، فمفيش رفض ولا إعادة محاولة.
  skipped;

  bool get ok => this == LocationSend.sent;
}

/// بيقرا قرار السيرفر من جسم الرد. الرفض الصريح (`ok: false`) بس هو
/// [LocationSend.rejected]؛ أي جسم تاني (سيرفر قديم بيرد `{}`) بيتعامل كنجاح.
LocationSend locationResultFrom(Object? body) {
  if (body is Map && body['ok'] == false) {
    // السبب جانب الكود: STALE_FIX / FUTURE_FIX / IMPLAUSIBLE_SPEED. بنسجّله
    // للّوج ونكمّل — مفيش إعادة محاولة على نفس القراية.
    debugPrint('location rejected: ${body['reason'] ?? body['error']}');
    return LocationSend.rejected;
  }
  return LocationSend.sent;
}

/// بيسجل الموقع على السيرفر. النتيجة بتقول اتسجل ولا اترفض ولا مفيش قراية.
Future<LocationSend> sendLocation() async {
  final fix = await currentFix();
  if (fix == null) return LocationSend.unavailable;
  final p = fix.position;
  final problem = fixProblem(accuracy: p.accuracy, capturedAt: p.timestamp);
  if (problem != null) {
    // نقطة مش صالحة: مش بنبعتها. بنسجّل السبب عشان يتشخص، والمندوب بيشوف
    // رسالة من الكيوبت إن موقعه مش بيتسجل.
    debugPrint('location skipped: $problem');
    return LocationSend.skipped;
  }
  try {
    final r = await Api.call(
      'POST',
      'courier/location',
      body: locationPayload(
        lat: p.latitude,
        lng: p.longitude,
        accuracy: p.accuracy,
        capturedAt: p.timestamp,
        source: fix.source,
      ),
    );
    return locationResultFrom(r);
  } catch (_) {
    return LocationSend.unavailable;
  }
}

/// هل إذن الموقع مقفول نهائيًا من النظام؟
///
/// في الحالة دي النظام مش هيعرض دايلوج الإذن تاني، فإعادة المحاولة لوحدها مش
/// كفاية: المندوب لازم يفتح إعدادات التطبيق ويفعّل الإذن بنفسه.
Future<bool> locationPermissionBlocked() async {
  try {
    return await Geolocator.checkPermission() ==
        LocationPermission.deniedForever;
  } catch (_) {
    return false;
  }
}

/// بتفتح إعدادات التطبيق في النظام (مش إعدادات الـGPS).
Future<bool> openAppSettingsPage() async {
  try {
    return await Geolocator.openAppSettings();
  } catch (_) {
    return false;
  }
}

/// موقع «سريع» للعمليات اللي السيرفر بيقبلها من غيره (كود الاستلام/التسليم).
///
/// قرار 2026-12-08: كود الاستلام أو التسليم المطابق هو الإثبات، والموقع إشارة
/// للمشرف مش شرط. فمينفعش نستنى الـGPS: [currentPosition] ممكن تقعد ~٣٥ ثانية
/// (١٥ دقة عالية + ٢٠ متوسطة) والمندوب شايف زرار ميت. هنا بناخد آخر موقع معروف
/// فورًا، ولو مفيش بنبعت من غيره — نبضة الموقع الدورية هي اللي بتحافظ على
/// last_location_at طازة.
Future<Position?> quickPosition() async {
  try {
    return await Geolocator.getLastKnownPosition();
  } catch (_) {
    return null;
  }
}
