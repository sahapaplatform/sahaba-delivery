import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/config.dart';
import '../location/location_service.dart';
import '../storage/me_cache.dart';
import '../storage/secure_store.dart';
import 'api_error.dart';

/// نداءات الباك اند: التوكن، تجديده، وإعادة المحاولة مرة واحدة بعد 401.
///
/// الطبقة دي متعرفش أي شاشة. اللي بيحصل لما الجلسة تخلص بيتنادى من [onSignedOut]
/// وmain هو اللي بيربطه بالرجوع لشاشة التفعيل (نفس قاعدة الأدمن).
class Api {
  static const base = apiBase;
  static String? token;

  /// سبب خروج الجلسة اللي السيرفر بعته (reason) في آخر 401، لو كان معروف.
  /// بيقراه الجذر عشان يعرض رسالة السبب بدل النص العام. null = مفيش سبب.
  static String? signOutReason;

  /// سبب محفوظ من جلسة سابقة: main بيقراه عند فتح التطبيق لو مفيش توكن،
  /// والجذر بيعرضه مرة على شاشة التفعيل.
  static String? pendingSignOutReason;

  /// بيتنادى لما الجلسة تخلص ومفيش تجديد. main بيربطه مرة واحدة.
  static void Function()? onSignedOut;

  static http.Client _c = http.Client();

  /// للاختبارات بس: تبديل عميل HTTP بعميل مزيف عشان نختبر مسار الـ401 والسبب.
  static set httpClient(http.Client c) => _c = c;

  /// كل نداء بيتثبت على منطقة قاعدة البيانات (eu-west-1) بدل أقرب نقطة للمستخدم:
  /// الدالة تبقى جانب قاعدة البيانات فزمن الاستعلام يبقى واحد لكل المستخدمين.
  /// (query parameter عشان الـCORS.)
  static Uri _u(String path) => Uri.parse('$base/$path').replace(
    queryParameters: {
      ...Uri.splitQueryString(Uri.parse('$base/$path').query),
      'forceFunctionRegion': functionRegion,
    },
  );

  static Future<bool>? _refreshing;

  static Future<bool> _refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  // التوكن بيعيش 7 أيام (COURIER_TTL في دالة api)؛ أول 401 بيجيبه من جديد ويعيد النداء.
  // الـ90 يوم بتاعة كود التفعيل، مش التوكن.
  static Future<bool> _doRefresh() async {
    final t = token;
    if (t == null) return false;
    try {
      final r = await _c
          .post(_u('courier/refresh'), headers: {'authorization': 'Bearer $t'})
          .timeout(httpTimeout);
      if (r.statusCode != 200) return false;
      final j = jsonDecode(r.body);
      if (j is! Map || j['token'] is! String) return false;
      await saveToken(j['token'] as String);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// تجديد صامت: بيتنداه الجذر عند فتح التطبيق والرجوع من الخلفية.
  /// مابيسجّلش خروج ومابيرميش لو فشل — التعامل مع الفشل بيفضل على أول 401 في أي نداء.
  static Future<void> refreshQuietly() async {
    if (token == null) return;
    await _refresh();
  }

  static Future<void> saveToken(String t) async {
    token = t;
    // تفعيل جديد بيبدأ بجلسة realtime جديدة، مش بتوكن جهاز قديم على نفس المتصفح
    await SecureStore.deleteRtRefresh();
    await SecureStore.writeToken(t);
  }

  /// خروج: الجلسة تتمسح من الجهاز، وبعدها [onSignedOut] هو اللي بينقل الشاشة.
  /// [reason] هو سبب الرفض من السيرفر لو كان معروف — خروج المستخدم بنفسه مابيبعتش سبب.
  static Future<void> forceLogout({String? reason}) async {
    signOutReason = reason;
    // السبب بيتحفظ على الجهاز: مندوب قفل التطبيق وفتحه تاني لازم يعرف ليه الجلسة اتقفلت.
    // خروج المستخدم بنفسه (reason = null) بيمسح السبب القديم.
    if (reason != null) {
      await SecureStore.writeSignOutReason(reason);
    } else {
      await SecureStore.deleteSignOutReason();
    }
    token = null;
    // كاش آخر /me بيتشال مع الجلسة: حساب تاني مايشوفش بيانات حساب قديم.
    await clearMeCache();
    resetLocationLimits();
    await SecureStore.deleteToken();
    // جلسة الـrealtime بتاعة الجهاز مالهاش لازمة بعد الخروج
    await SecureStore.deleteRtRefresh();
    onSignedOut?.call();
  }

  /// إعادة النداء مسموحة لما يكون الخطأ شبكة (مفيش رد خالص)، مش لما يكون
  /// timeout: الـtimeout معناه السيرفر ماردش، وإعادة نفس النداء بتضاعف الانتظار
  /// بدل ما تحل حاجة. والنداء اللي اتعمل له refresh مابيعملش إعادة شبكة تانية،
  /// فالحد الأقصى ٣ محاولات للنداء الواحد.
  static bool shouldRetryGet(Object error, {required bool afterRefresh}) {
    if (afterRefresh) return false;
    if (error is TimeoutException) return false;
    return true;
  }

  /// reason من جسم الرد لو موجود، من غير ما نرمي لو الجسم مش JSON.
  static String? _reasonOf(http.Response r) {
    if (r.body.isEmpty) return null;
    try {
      final j = jsonDecode(r.body);
      return j is Map && j['reason'] is String ? j['reason'] as String : null;
    } catch (_) {
      return null;
    }
  }

  static Future<dynamic> call(
    String method,
    String path, {
    Object? body,
    bool auth = true,
    bool retried = false,
  }) async {
    final uri = _u(path);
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

    final timeout = method == 'GET' ? httpReadTimeout : httpTimeout;
    http.Response r;
    try {
      r = await send().timeout(timeout);
    } catch (e) {
      if (method != 'GET' || !shouldRetryGet(e, afterRefresh: retried)) rethrow;
      r = await send().timeout(timeout);
    }
    if (r.statusCode == 401 && auth && token != null) {
      // محاولة تجديد واحدة. لو النداء فضل 401 بعد التجديد (جهاز تاني فتح الحساب
      // في نفس اللحظة) لازم نسجّل خروج كمان — وإلا التطبيق يفضل على شاشة فيها
      // أخطاء وجلسة ميتة من غير ما يرجع لشاشة التفعيل.
      if (!retried && await _refresh())
        return call(method, path, body: body, auth: auth, retried: true);
      // سبب الرفض جانب الكود: بيقول للمندوب يعمل إيه (جلسة خلصت / كود اتغير / حساب موقوف).
      final reason = _reasonOf(r);
      await forceLogout(reason: reason);
      throw ApiError('UNAUTHENTICATED', reason: reason);
    }
    final j = _decodeBody(r);
    if (r.statusCode >= 400) {
      // reason جانب الكود بيقول للمندوب يعمل إيه (جلسة خلصت / كود اتغير / حساب موقوف).
      final reason = j is Map && j['reason'] is String
          ? j['reason'] as String
          : null;
      throw ApiError(
        j is Map ? '${j['error'] ?? 'ERROR'}' : 'ERROR',
        reason: reason,
      );
    }
    // ٢٠٠ بجسم مش JSON مش رد سليم من الـAPI: بنرميه كخطأ عادي بدل ما نرجّع null
    // لنداء بيتوقع Map (كان بيطلع FormatException ورسالة «مفيش اتصال»).
    if (j == null) throw ApiError('ERROR');
    return j;
  }

  /// جسم الرد كـJSON، أو null لو الجسم مش JSON.
  ///
  /// البوابة بترجع HTML في ٥٠٢/٥٠٤، وjsonDecode كان بيرمي FormatException قبل ما
  /// نوصل لتحويل الكود لرسالة — فالمندوب كان بيشوف «مفيش اتصال» والسيرفر شغال،
  /// وعدّاد الـbackoff كان بيحسبها فشل شبكة.
  static Object? _decodeBody(http.Response r) {
    if (r.body.isEmpty) return const <String, dynamic>{};
    try {
      return jsonDecode(r.body);
    } catch (_) {
      return null;
    }
  }
}
