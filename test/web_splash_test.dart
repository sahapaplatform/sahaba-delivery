// حارس على شاشة التحميل في الويب:
//  ١) عطل «الصفحة البيضا»: لازم يكون فيه شاشة تحميل HTML بترسم قبل الـbundle.
//  ٢) عطل «المربعات»: النص العربي في الشاشة بيتحط قبل ما Flutter يشتغل، فلو
//     اتساب على خط الجهاز بيطلع مربعات على أي جهاز مفيهوش خط عربي (لينكس/CI).
//     لازم @font-face بيشاور على خط مقصوص مضمّن مع التطبيق، والشاشة تستخدمه.
import 'dart:io';
import 'dart:ui' show Color;

import 'package:courier/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

const _splashFont = 'web/fonts/splash-arabic.ttf';

String _hex(Color c) {
  final rgb = c.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).toUpperCase().padLeft(6, '0')}';
}

/// كل الـcodepoints في جدول cmap (فورمات 4 و12).
Set<int> _cmapOf(String path) {
  final b = File(path).readAsBytesSync();
  int u16(int o) => (b[o] << 8) | b[o + 1];
  int u32(int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  final numTables = u16(4);
  var cmapOff = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    if (String.fromCharCodes(b.sublist(rec, rec + 4)) == 'cmap') {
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
      final deltaOff = startOff + segX2;
      final rangeOff = deltaOff + segX2;
      for (var s = 0; s < segs; s++) {
        final end = u16(endOff + s * 2);
        final start = u16(startOff + s * 2);
        final delta = u16(deltaOff + s * 2);
        final ro = u16(rangeOff + s * 2);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          int g;
          if (ro == 0) {
            g = (c + delta) & 0xFFFF;
          } else {
            final gi = rangeOff + s * 2 + ro + (c - start) * 2;
            if (gi + 1 >= b.length) continue;
            g = u16(gi);
            if (g != 0) g = (g + delta) & 0xFFFF;
          }
          if (g != 0) out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(off + 12);
      for (var g = 0; g < groups; g++) {
        final o = off + 16 + g * 12;
        final start = u32(o);
        final end = u32(o + 4);
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

/// نص شاشة التحميل اللي المتصفح بيرسمه فعلًا (جوه #boot-splash).
String _splashMarkup(String html) {
  final start = html.indexOf('<div id="boot-splash"');
  expect(start, greaterThan(0), reason: 'مفيش عنصر شاشة التحميل');
  final end = html.indexOf('<!-- نهاية شاشة التحميل -->');
  expect(end, greaterThan(start), reason: 'شاشة التحميل ملهاش نهاية واضحة');
  return html.substring(start, end);
}

void main() {
  final file = File('web/index.html');

  test('شاشة التحميل موجودة وقبل سكربت Flutter', () {
    expect(file.existsSync(), isTrue, reason: 'web/index.html مش موجود');
    final html = file.readAsStringSync();

    expect(
      html.contains('id="boot-splash"'),
      isTrue,
      reason: 'index.html مالوش شاشة تحميل HTML — أول زيارة هتبقى صفحة بيضا',
    );

    final splashAt = html.indexOf('id="boot-splash"');
    final bootstrapAt = html.indexOf('flutter_bootstrap.js');
    expect(bootstrapAt, greaterThan(0), reason: 'سكربت flutter_bootstrap.js مش موجود');
    expect(
      bootstrapAt,
      greaterThan(splashAt),
      reason: 'شاشة التحميل لازم تتحط قبل سكربت Flutter عشان ترسم الأول',
    );
  });

  test('شاشة التحميل بتتشال على أول فريم من Flutter', () {
    final html = file.readAsStringSync();
    expect(
      html.contains("addEventListener('flutter-first-frame'"),
      isTrue,
      reason: 'مفيش استماع لحدث flutter-first-frame — الشاشة هتفضل فوق التطبيق',
    );
    expect(
      html.contains("querySelector('flutter-view')"),
      isTrue,
      reason: 'مفيش شبكة أمان بتشيل الشاشة لو الحدث مش وصل',
    );
  });

  test('في مهلة على التهيئة، وبعدها رسالة خطأ بالعربي وزر إعادة محاولة', () {
    final html = file.readAsStringSync();

    // عطل: الملفات نزلت 200 بس المحرك مابصمش أي طبقة رسم (flt-glass-pane = 0)،
    // والشاشة فضلت «جاري التحميل» للأبد من غير رسالة ولا إعادة محاولة.
    expect(
      html.contains('TIMEOUT_MS'),
      isTrue,
      reason: 'مفيش مهلة على التهيئة — الشاشة ممكن تفضل «جاري التحميل» للأبد',
    );
    final timeout = RegExp(r'TIMEOUT_MS\s*=\s*(\d+)').firstMatch(html);
    expect(timeout, isNotNull, reason: 'قيمة المهلة مش موجودة في السكربت');
    final ms = int.parse(timeout!.group(1)!);
    expect(ms, greaterThanOrEqualTo(20000), reason: 'المهلة أقصر من ٢٠ ثانية');
    expect(ms, lessThanOrEqualTo(30000), reason: 'المهلة أطول من ٣٠ ثانية');

    expect(
      html.contains("querySelector('flt-glass-pane')"),
      isTrue,
      reason: 'المهلة لازم تتأكد إن المحرك ركّب طبقة رسم (flt-glass-pane)',
    );
    expect(
      html.contains("getElementById('boot-error')"),
      isTrue,
      reason: 'مفيش عنصر رسالة الخطأ',
    );
    expect(
      html.contains('التطبيق مافتحش'),
      isTrue,
      reason: 'رسالة الخطأ مش بالعربي/مش موجودة',
    );
    expect(
      html.contains('حاول تاني'),
      isTrue,
      reason: 'مفيش زر إعادة المحاولة',
    );
    expect(
      html.contains("addEventListener('click'"),
      isTrue,
      reason: 'زر إعادة المحاولة مالوش مستمع',
    );
    expect(
      html.contains('window.location.reload()'),
      isTrue,
      reason: 'زر إعادة المحاولة مش بيعيد تحميل الصفحة',
    );
    expect(
      html.contains("console.error('[boot] engine_mount_timeout'"),
      isTrue,
      reason: 'الحدث مش بيتسجّل في اللوج — مش هعرف يتكرر قد إيه',
    );
  });

  test('شعار الشاشة ملف موجود بمسار مش بيتغيّر مع البناء', () {
    final html = file.readAsStringSync();
    const logo = 'icons/boot-logo.webp';
    expect(html.contains(logo), isTrue, reason: 'شاشة التحميل مش بتشاور على الشعار');
    expect(
      File('web/$logo').existsSync(),
      isTrue,
      reason: 'web/$logo مش موجود — الصورة هتطلع مكسورة',
    );
  });

  test('ألوان شاشة التحميل هي ألوان الثيم نفسها', () {
    final html = file.readAsStringSync().toUpperCase();
    expect(
      html.contains(_hex(kBg).toUpperCase()),
      isTrue,
      reason: 'خلفية الشاشة لازم تكون kBg (${_hex(kBg)}) زي باقي التطبيق',
    );
    expect(
      html.contains(_hex(kBrand).toUpperCase()),
      isTrue,
      reason: 'لون نقاط التحميل لازم يكون kBrand (${_hex(kBrand)})',
    );
  });

  test('@font-face للعربي موجود وبيشاور على خط من نفس الدومين', () {
    final html = file.readAsStringSync();
    expect(
      html.contains('@font-face'),
      isTrue,
      reason: 'مفيش @font-face — النص العربي في الشاشة هيعتمد على خط الجهاز',
    );
    expect(
      html.contains("font-family: 'SahabaSplash'"),
      isTrue,
      reason: 'اسم عيلة الخط في @font-face مش SahabaSplash',
    );
    expect(
      html.contains("url('fonts/splash-arabic.ttf')"),
      isTrue,
      reason: 'الخط لازم يتحمّل من ملف مع التطبيق على نفس الدومين',
    );
    final face = html.substring(html.indexOf('@font-face'), html.indexOf('}', html.indexOf('@font-face')));
    expect(
      face.contains('http'),
      isFalse,
      reason: 'الخط لازم يتحمّل من نفس الدومين، مش من CDN خارجي زي gstatic',
    );
    expect(
      File(_splashFont).existsSync(),
      isTrue,
      reason: '$_splashFont مش موجود — الشاشة هتقع على خط الجهاز',
    );
  });

  test('شاشة التحميل بتستخدم الخط المقصوص', () {
    final html = file.readAsStringSync();
    final style = html.substring(html.indexOf('#boot-splash {'), html.indexOf('}', html.indexOf('#boot-splash {')));
    expect(
      style.contains("'SahabaSplash'"),
      isTrue,
      reason: 'شاشة التحميل مش بتستخدم SahabaSplash في font-family',
    );
  });

  test('الخط المقصوص بيغطي كل حرف عربي في الشاشة', () {
    final needed = _splashMarkup(file.readAsStringSync())
        .runes
        .where((r) => r > 0x7F)
        .toSet();
    expect(needed, isNotEmpty, reason: 'مفيش نص عربي في شاشة التحميل؟');

    final covered = _cmapOf(_splashFont);
    final missing = needed.where((r) => !covered.contains(r)).toList();
    expect(
      missing,
      isEmpty,
      reason: 'الحروف دي مش في الخط المقصوص: '
          '${missing.map(String.fromCharCode).join()} — أعد توليد '
          'web/fonts/splash-arabic.ttf بالحروف الجديدة',
    );
  });
}
