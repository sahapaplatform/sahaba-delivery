import 'package:geolocator/geolocator.dart';

import '../network/api.dart';

/// الموقع الحالي، أو null لو الصلاحية/الـGPS مش متاحة.
Future<Position?> currentPosition() async {
  try {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
    try {
      return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
    } catch (_) {
      // دقة عالية جوه مبنى أو تحت سقف كتير بتفشل. بنجرب دقة متوسطة، وبعدها آخر موقع معروف،
      // عشان المندوب مايتقفلش عليه الطلبات بسبب قراية GPS واحدة فشلت.
      try {
        return await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)));
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
    }
  } catch (_) {
    return null;
  }
}

/// بيسجل الموقع على السيرفر. بيرجع true بس لو الموقع اتسجل فعلًا.
Future<bool> sendLocation() async {
  final p = await currentPosition();
  if (p == null) return false;
  try {
    await Api.call('POST', 'courier/location', body: {'lat': p.latitude, 'lng': p.longitude, 'accuracy': p.accuracy});
    return true;
  } catch (_) {
    return false;
  }
}
