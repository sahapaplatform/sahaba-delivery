import 'package:flutter/material.dart';

/// سلم مقاسات الخط الواحد للتطبيق (نفس سلم الأدمن).
/// أي `fontSize` في شاشة لازم يتاخد من هنا، مش رقم مكتوب بالإيد.
abstract final class AppText {
  static const double sizeXxs = 11;
  static const double sizeXs = 12;
  static const double sizeSm = 13;
  static const double sizeMd = 14;
  static const double sizeLg = 16;
  static const double sizeXl = 18;
  static const double size2xl = 20;
  static const double size3xl = 24;
  static const double size4xl = 32;

  // ===== ستايلات جاهزة =====
  static const TextStyle pageTitle =
      TextStyle(fontSize: size2xl, fontWeight: FontWeight.w800, height: 1.3);
  static const TextStyle sectionTitle =
      TextStyle(fontSize: sizeLg, fontWeight: FontWeight.w800, height: 1.35);
  static const TextStyle cardTitle =
      TextStyle(fontSize: sizeLg, fontWeight: FontWeight.w800, height: 1.4);
  static const TextStyle label =
      TextStyle(fontSize: sizeMd, fontWeight: FontWeight.w700, height: 1.4);
  static const TextStyle body =
      TextStyle(fontSize: sizeMd, fontWeight: FontWeight.w400, height: 1.5);
  static const TextStyle caption =
      TextStyle(fontSize: sizeSm, fontWeight: FontWeight.w400, height: 1.4);
  static const TextStyle captionBold =
      TextStyle(fontSize: sizeSm, fontWeight: FontWeight.w700, height: 1.4);
  static const TextStyle button =
      TextStyle(fontSize: sizeMd, fontWeight: FontWeight.w700, height: 1.4);

  /// الأرقام (المبالغ، الأكواد): أرقام بعرض واحد عشان تتراص.
  static const TextStyle number = TextStyle(
    fontSize: sizeMd,
    fontWeight: FontWeight.w800,
    height: 1.4,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// اسم الخط الوحيد للتطبيق: خط عربي مضمّن في assets ومتسجل في pubspec (fonts).
/// ممنوع نعتمد على خط الجهاز أو على تحميل خط من الإنترنت وقت التشغيل: الويب
/// كان بينزّل Noto من fonts.gstatic.com، ولو الشبكة حجبته كل العربي بيبقى مربعات.
const kFontFamily = 'NotoSansArabic';

/// خط احتياطي للرموز اللي خط العربي مش بيغطيها (# والأقواس). Roboto هو خط
/// فلاتر الافتراضي، موجود في كل بناء، وفي الاختبار بنحمّله عشان اللقطات تطلع بنص حقيقي.
const kFontFallback = ['Roboto'];
