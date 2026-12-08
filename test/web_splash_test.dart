// حارس على عطل «الصفحة البيضاء للمندوب»: index.html لازم يكون فيه شاشة تحميل
// HTML بترسم قبل ما الـbundle والـcanvaskit ينزّلوا (٨٫٤ ميجا مع بعض على أول
// زيارة)، وبتتشال أول ما Flutter يرسم أول فريم. من غيرها الصفحة تفضل بيضا
// ١٢–١٥ ثانية على أول زيارة — ده اللي وكيل المراجعة شافه ٧ و٨ ديسمبر ٢٠٢٦.
import 'dart:io';
import 'dart:ui' show Color;

import 'package:courier/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

String _hex(Color c) {
  final rgb = c.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).toUpperCase().padLeft(6, '0')}';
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

  test('شعار الشاشة ملف موجود بمسار مش بيتغيّر مع البناء', () {
    final html = file.readAsStringSync();
    const logo = 'icons/boot-logo.webp';
    expect(html.contains(logo), isTrue, reason: 'شاشة التحميل مش بتشاور على الشعار');
    expect(
      File('web/$logo').existsSync(),
      isTrue,
      reason: 'web/$logo مش موجود — الصورة هتطلع مكسورة',
    );
    // مسار الشعار في index.html لازم يبقى غير مُهشَّم: أسماء الأصول في
    // build web --web-content-hash بتتغيّر مع كل بناء، والـindex.html مش متكاش.
    expect(
      html.contains('icons/boot-logo.webp'),
      isTrue,
      reason: 'الشعار لازم يتحمّل من مسار ثابت مش من اسم مُهشَّم',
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
}
