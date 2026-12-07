// حارس على العطل اللي بلّغ عنه المراجع (صف ١١٢): الخط العربي كان موجود كـasset بس مش
// متسجّل في قسم fonts، فالويب كان بينزّل Noto من fonts.gstatic.com وقت التشغيل، ولو
// الشبكة بطّلت أو حجبته كل العربي بيبقى مربعات.
import 'dart:io';

import 'package:courier/core/theme/app_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('الخط العربي متسجل في pubspec كخط مش مجرد asset', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();

    expect(File('assets/fonts/NotoSansArabic-Regular.ttf').existsSync(), isTrue,
        reason: 'ملف الخط نفسه مش موجود في الريبو');
    expect(RegExp(r'^  fonts:\s*$', multiLine: true).hasMatch(pubspec), isTrue,
        reason: 'قسم fonts: ناقص في pubspec، فالخط مش هيتضمّن في البناء');
    expect(pubspec.contains('family: $kFontFamily'), isTrue,
        reason: 'الثيم بيستخدم $kFontFamily ومفيش family بالاسم ده في pubspec');
    expect(pubspec.contains('asset: assets/fonts/NotoSansArabic-Regular.ttf'), isTrue,
        reason: 'الخط مش متسجل تحت الـfamily');
  });

  test('مش بنعتمد على خط الجهاز ولا على تحميل من الإنترنت', () {
    expect(kFontFamily, isNot('sans'));
    expect(kFontFamily, isNot('Roboto'));
    expect(kFontFallback, isNotEmpty,
        reason: 'خط العربي مفيهوش # والأقواس، لازم fallback');
  });
}
