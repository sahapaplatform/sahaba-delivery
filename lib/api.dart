import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'push.dart';
import 'screens/activate.dart';

class Api {
  static const base = 'https://tarcvpgbkznnpsnyxuth.supabase.co/functions/v1/api';
  static String? token;
  static final http.Client _c = http.Client();
  static Future<bool>? _refreshing;

  static Future<bool> _refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  // Token lives 90 days: the first 401 swaps it for a fresh one and retries.
  static Future<bool> _doRefresh() async {
    final t = token;
    if (t == null) return false;
    try {
      final r = await _c
          .post(Uri.parse('$base/courier/refresh'), headers: {'authorization': 'Bearer $t'})
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return false;
      final j = jsonDecode(r.body);
      if (j is! Map || j['token'] is! String) return false;
      await saveToken(j['token'] as String);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveToken(String t) async {
    token = t;
    final p = await SharedPreferences.getInstance();
    // تفعيل جديد بيبدأ بجلسة realtime جديدة، مش بتوكن جهاز قديم على نفس المتصفح
    await p.remove('rt_refresh');
    await p.setString('token', t);
  }

  static Future<void> forceLogout() async {
    token = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    // جلسة الـrealtime بتاعة الجهاز مالهاش لازمة بعد الخروج
    await p.remove('rt_refresh');
    final nav = navKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const ActivateScreen()), (_) => false);
      final ctx = navKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('الجلسة انتهت، فعّل الحساب تاني')));
      }
    }
  }

  static Future<dynamic> call(String method, String path,
      {Object? body, bool auth = true, bool retried = false}) async {
    final uri = Uri.parse('$base/$path');
    final b = body == null ? null : jsonEncode(body);
    Future<http.Response> send() {
      final h = <String, String>{'content-type': 'application/json'};
      if (auth && token != null) h['authorization'] = 'Bearer $token';
      return switch (method) {
        'GET' => _c.get(uri, headers: h),
        'POST' => _c.post(uri, headers: h, body: b),
        'DELETE' => _c.delete(uri, headers: h, body: b),
        _ => throw Exception('bad method'),
      };
    }

    http.Response r;
    try {
      r = await send().timeout(const Duration(seconds: 20));
    } catch (_) {
      if (method != 'GET') rethrow;
      r = await send().timeout(const Duration(seconds: 20));
    }
    if (r.statusCode == 401 && auth && token != null && !retried) {
      if (await _refresh()) return call(method, path, body: body, auth: auth, retried: true);
      await forceLogout();
      throw ApiError('UNAUTHENTICATED');
    }
    final j = r.body.isEmpty ? {} : jsonDecode(r.body);
    if (r.statusCode >= 400) throw ApiError(j is Map ? '${j['error'] ?? 'ERROR'}' : 'ERROR');
    return j;
  }
}

class ApiError implements Exception {
  final String code;
  ApiError(this.code);
  @override
  String toString() => code;
}

const _errAr = {
  'INVALID_CODE': 'الكود غلط',
  'INVALID_REQUEST': 'الطلب ده مش متاح دلوقتي',
  'INVALID_STATUS_TRANSITION': 'حالة الطلب اتغيرت، حدّث الشاشة',
  'FINISH_ORDER_FIRST': 'خلّص طلبك الحالي الأول',
  'NOT_ARRIVED': 'لازم تكون وصلت الأول',
  'NOT_ASSIGNED': 'الطلب اتشال منك، مش هتقدر تسجّل وصول',
  'ADDRESS_LOCKED': 'العنوان مقفول',
  'TOO_MANY_ATTEMPTS': 'محاولات كتير، كلّم الدعم',
  'RATE_LIMITED': 'استنى شوية وجرّب تاني',
  'UNAUTHENTICATED': 'الجلسة انتهت',
};

String errText(Object e) {
  if (e is ApiError) return _errAr[e.code] ?? 'حصلت مشكلة، جرّب تاني';
  return 'مفيش اتصال بالإنترنت';
}
