// حارس على العطل اللي بلّغ عنه المستخدم: اسم متجر فيه «[TEST]» كان بيطلع مربعات
// فارغة. السبب إن خط العربي المضمّن مفيهوش أقواس مربعة ولا لاتيني ولا «…»،
// والـfallback («Roboto») ماكانش موجود كـasset، فالويب مالاقاش حرف يرسمه.
//
// الاختبار ده بيقرا ملفات الخطوط المضمّنة نفسها (جدول cmap) ويتأكد إن كل حرف
// ممكن يظهر في التطبيق موجود في خط من الاتنين.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _arabic = 'assets/fonts/NotoSansArabic-Regular.ttf';
const _latin = 'assets/fonts/Roboto-Regular.ttf';
const _latinBold = 'assets/fonts/Roboto-Bold.ttf';

/// الحروف اللي أي اسم متجر/عنوان/مبلغ ممكن يحتاجها: ASCII كله (حروف لاتيني،
/// أرقام، أقواس [] () ، # % / : -) + علامات الترقيم اللي التطبيق بيكتبها.
final Set<int> _required = {
  for (var c = 0x20; c <= 0x7E; c++) c,
  for (var c = 0xA0; c <= 0xFF; c++) c, // × ÷ é … (أسماء لاتينية)
  0x2026, // …
  0x2013, // –
  0x2014, // —
  0x2022, // •
  0x2018, 0x2019, 0x201C, 0x201D, // ‘ ’ “ ”
  // → مش مطلوب: مابيتكتبش في أي نص للمستخدم، موجود في كومنتات بس، وRoboto مفيهوش.
  0x2212, // − (سالب في رسايل الخطأ)
};

/// كل الـcodepoints في جدول cmap (فورمات 4 و12).
Set<int> cmapOf(String path) {
  final b = File(path).readAsBytesSync();
  int u16(int o) => (b[o] << 8) | b[o + 1];
  int u32(int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  final numTables = u16(4);
  var cmapOff = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes(b.sublist(rec, rec + 4));
    if (tag == 'cmap') {
      cmapOff = u32(rec + 8);
      break;
    }
  }
  if (cmapOff < 0) throw StateError('مفيش cmap في $path');

  final out = <int>{};
  final n = u16(cmapOff + 2);
  for (var i = 0; i < n; i++) {
    final rec = cmapOff + 4 + i * 8;
    final off = cmapOff + u32(rec + 4);
    final format = u16(off);
    if (format == 4) {
      final segX2 = u16(off + 6);
      final segs = segX2 ~/ 2;
      final endOff = off + 14;
      final startOff = endOff + segX2 + 2;
      for (var s = 0; s < segs; s++) {
        final end = u16(endOff + s * 2);
        final start = u16(startOff + s * 2);
        if (start == 0xFFFF) continue;
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(off + 12);
      for (var g = 0; g < groups; g++) {
        final go = off + 16 + g * 12;
        final start = u32(go);
        final end = u32(go + 4);
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  test('الخطوط المضمّنة بتغطي الأقواس واللاتيني والأرقام جنب العربي', () {
    final arabic = cmapOf(_arabic);
    final latin = cmapOf(_latin);
    final union = {...arabic, ...latin};

    final missing = _required.where((c) => !union.contains(c)).toList()..sort();
    expect(
      missing,
      isEmpty,
      reason: 'الحروف دي مش موجودة في أي خط مضمّن وهتطلع مربعات: '
          '${missing.map((c) => '${String.fromCharCode(c)} (U+${c.toRadixString(16)})').join(', ')}',
    );

    // الأقواس المربعة تحديدًا: هي اللي اتبلّغ عنها، ولازم تفضل في خط الـfallback.
    for (final c in [0x5B, 0x5D]) {
      expect(latin.contains(c), isTrue, reason: 'القوس ${String.fromCharCode(c)} ناقص من خط الـfallback');
    }
    // والعربي لازم يفضل في خطه هو (مش بنعتمد على fallback للعربي).
    for (final c in [0x062C, 0x0660, 0x0661]) {
      expect(arabic.contains(c), isTrue, reason: 'حرف عربي/رقم عربي ناقص من الخط العربي');
    }
  });

  test('خط الـfallback متسجل في pubspec بوزنين', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(File(_latin).existsSync(), isTrue);
    expect(File(_latinBold).existsSync(), isTrue);
    expect(pubspec.contains('family: Roboto'), isTrue,
        reason: 'الثيم بيستخدم Roboto كـfallback، لازم يكون متسجل كـfont مش asset');
    expect(pubspec.contains('asset: assets/fonts/Roboto-Regular.ttf'), isTrue);
    expect(pubspec.contains('asset: assets/fonts/Roboto-Bold.ttf'), isTrue);
    expect(File('assets/fonts/Roboto_LICENSE.txt').existsSync(), isTrue,
        reason: 'رخصة Roboto لازم تفضل مع الخط');
  });
}
