import 'package:geolocator/geolocator.dart';

import '../network/api.dart';

/// الموقع الحالي، أو null لو الصلاحية/الـGPS مش متاحة.
Future<Position?> currentPosition() async {
  try {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied)
      p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever)
      return null;
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      // دقة عالية جوه مبنى أو تحت سقف كتير بتفشل. بنجرب دقة متوسطة، وبعدها آخر موقع معروف،
      // عشان المندوب مايتقفلش عليه الطلبات بسبب قراية GPS واحدة فشلت.
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 20),
          ),
        );
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
    }
  } catch (_) {
    return null;
  }
}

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
  unavailable;

  bool get ok => this == LocationSend.sent;
}

/// بيقرا قرار السيرفر من جسم الرد. الرفض الصريح (`ok: false`) بس هو
/// [LocationSend.rejected]؛ أي جسم تاني (سيرفر قديم بيرد `{}`) بيتعامل كنجاح.
LocationSend locationResultFrom(Object? body) {
  if (body is Map && body['ok'] == false) return LocationSend.rejected;
  return LocationSend.sent;
}

/// بيسجل الموقع على السيرفر. النتيجة بتقول اتسجل ولا اترفض ولا مفيش قراية.
Future<LocationSend> sendLocation() async {
  final p = await currentPosition();
  if (p == null) return LocationSend.unavailable;
  try {
    final r = await Api.call(
      'POST',
      'courier/location',
      body: {'lat': p.latitude, 'lng': p.longitude, 'accuracy': p.accuracy},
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
    return await Geolocator.checkPermission() == LocationPermission.deniedForever;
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
