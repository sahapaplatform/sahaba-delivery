import 'package:flutter/material.dart';

/// مقياس المسافات الواحد (4 / 8 / 12 / 16 / 24 / 32 / 48).
/// كل مسافة أو حشو في الشاشات بيتاخد من هنا عشان يتظبط من مكان واحد.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const Widget gapXs = SizedBox(height: xs);
  static const Widget gapSm = SizedBox(height: sm);
  static const Widget gapMd = SizedBox(height: md);
  static const Widget gapLg = SizedBox(height: lg);
  static const Widget gapXl = SizedBox(height: xl);

  static const Widget hGapXs = SizedBox(width: xs);
  static const Widget hGapSm = SizedBox(width: sm);
  static const Widget hGapMd = SizedBox(width: md);
  static const Widget hGapLg = SizedBox(width: lg);
}

/// أنصاف الأقطار (الزوايا) — الكروت والشارات والحقول من نفس السلم.
abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 14;
  static const double xl = 16;
  static const double pill = 999;

  static const BorderRadius rXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rPill = BorderRadius.all(Radius.circular(pill));
}

/// مقاسات ثابتة متكررة (ارتفاعات الأزرار والحقول وحواف الشاشة).
abstract final class AppSizes {
  /// حافة صفحة المندوب: 10 زي ما الشاشات متظبطة عليه.
  static const double pagePad = 10;

  /// ارتفاع الـAppBar: مضغوط عشان الشاشة كلها تبان من غير سكرول.
  static const double toolbar = 44;

  /// ارتفاع عناصر التحكم (زرار/حقل).
  static const double control = 44;

  /// صندوق كود من رقم واحد.
  static const double codeBox = 52;

  /// أقل ارتفاع لزرار الإجراء الأساسي في البانل.
  static const double action = 40;
}
