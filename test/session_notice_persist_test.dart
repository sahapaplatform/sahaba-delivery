// جهاز واحد للمندوب (صف 64e38842): الجهاز القديم لما يتقفل لازم يعرف السبب
// حتى لو قفل التطبيق وفتحه تاني — السبب بيتحفظ على الجهاز ويتعرض على شاشة التفعيل.
import 'package:courier/app/app_cubit.dart';
import 'package:courier/app/app_repo.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api.dart';
import 'package:courier/core/storage/secure_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepo implements AppRepo {
  _FakeRepo(this.signedIn);
  @override
  final bool signedIn;
  @override
  Future<void> logout() async {}
}

/// secure storage مزيّف في الذاكرة، عشان نشوف اللي بيتكتب فعلًا.
final Map<String, String> _store = {};

void _mockSecureStore() {
  const ch = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(ch, (call) async {
    final a = (call.arguments as Map?) ?? const {};
    final key = a['key'] as String?;
    switch (call.method) {
      case 'write':
        if (key != null) _store[key] = a['value'] as String? ?? '';
        return null;
      case 'read':
        return key == null ? null : _store[key];
      case 'delete':
        if (key != null) _store.remove(key);
        return null;
      case 'readAll':
        return Map<String, String>.from(_store);
      case 'deleteAll':
        _store.clear();
        return null;
    }
    return null;
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _store.clear();
    _mockSecureStore();
    Api.token = 'old-device-token';
    Api.signOutReason = null;
    Api.pendingSignOutReason = null;
    Api.onSignedOut = null;
  });

  tearDown(() {
    Api.token = null;
    Api.signOutReason = null;
    Api.pendingSignOutReason = null;
    Api.onSignedOut = null;
  });

  test('قفل الجلسة بسبب بيحفظ السبب على الجهاز', () async {
    await Api.forceLogout(reason: 'session_replaced');
    expect(_store[SecureStore.signOutReasonKey], 'session_replaced');
    expect(await SecureStore.readSignOutReason(), 'session_replaced');
  });

  test('الخروج اليدوي بيمسح السبب القديم', () async {
    _store[SecureStore.signOutReasonKey] = 'session_replaced';
    await Api.forceLogout();
    expect(_store.containsKey(SecureStore.signOutReasonKey), isFalse);
  });

  test('فتح التطبيق بعد القفل: شاشة التفعيل بتعرض رسالة الجهاز التاني', () async {
    final cubit = AppCubit(repo: _FakeRepo(false), initialNotice: 'session_replaced');
    expect(cubit.state.signedIn, isFalse);
    expect(cubit.state.notice, kSessionReplaced);
    cubit.close();
  });

  test('سبب محفوظ غير معروف مابيعرضش رسالة غلط', () async {
    final cubit = AppCubit(repo: _FakeRepo(false), initialNotice: 'weird_reason');
    expect(cubit.state.notice, isNull);
    cubit.close();
  });

  test('جلسة شغالة مابتاخدش رسالة محفوظة قديمة', () async {
    final cubit = AppCubit(repo: _FakeRepo(true), initialNotice: 'session_replaced');
    expect(cubit.state.signedIn, isTrue);
    expect(cubit.state.notice, isNull);
    cubit.close();
  });

  test('التفعيل الجديد بيمسح السبب المحفوظ', () async {
    _store[SecureStore.signOutReasonKey] = 'session_replaced';
    final cubit = AppCubit(repo: _FakeRepo(false), initialNotice: 'session_replaced');
    cubit.loginDone();
    expect(cubit.state.signedIn, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(_store.containsKey(SecureStore.signOutReasonKey), isFalse);
    cubit.close();
  });
}
