import 'package:flutter/material.dart';

// كل ألوان التطبيق هنا. أي لون جديد يتضاف هنا باسمه، وممنوع Color(0x...) جوه الشاشات.
// هوية سحابة الخضرا (متسحوبة من اللوجو). قيم البالِت دي ثابتة ومش بتتغير مع الباكدج المشترك.

const kBrand = Color(0xFF0F6944);
const kBrandSoft = Color(0x1A0F6944);
const kBrandLine = Color(0x800F6944); // حد أخضر هادي — للصندوق اللي عليه الدور من غير ما يبان كأنه واخد focus
const kBrandTint = Color(0xFFEFF6F1); // خلفية الكروت والأقسام على جهة البراند
const kInk = Color(0xFF1A2B22); // أسود قريب وفيه مسحة خضرا
const kMuted = Color(0xFF6B7A71);
const kLine = Color(0xFFE4EAE6); // حدود رفيعة
const kBg = Color(0xFFF4F7F5); // خلفية التطبيق
const kWhite = Color(0xFFFFFFFF);

// ألوان الحالات (المصدر الوحيد: خريطة statusColor تحت بتقرأ من هنا)
const kStatusNew = Color(0xFFD97706);
const kStatusConfirmed = Color(0xFF2563EB);
const kStatusPreparing = Color(0xFF7C3AED);
const kStatusReady = kBrand;
const kStatusOutForDelivery = Color(0xFF0E7490);
const kStatusDelivered = Color(0xFF4B5563);
const kStatusCancelled = Color(0xFFDC2626);

// عناصر الحالة (سويتش الإتاحة، الحقول)
const kSwitchOff = Color(0xFFCBD5CE);
const kDanger = Color(0xFFDC2626);
const kDangerTint = Color(0xFFFDECEC); // خلفية شريط قفل المديونية

// بانر "متاح بس الموقع مش شغال"
const kWarnBg = Color(0xFFFFF4E5);
const kWarnIcon = Color(0xFFB26A00);
const kWarnText = Color(0xFF8A5200);

/// لون حالة الطلب. الحالة اللي مش معروفة بترجع [kMuted].
Color statusColor(String s) => switch (s) {
      'new' => kStatusNew,
      'confirmed' => kStatusConfirmed,
      'preparing' => kStatusPreparing,
      'ready' => kStatusReady,
      'out_for_delivery' => kStatusOutForDelivery,
      'delivered' => kStatusDelivered,
      'cancelled' => kStatusCancelled,
      _ => kMuted,
    };
