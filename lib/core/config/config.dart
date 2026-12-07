/// إعدادات التطبيق في مكان واحد: عنوان الباك اند، منطقة الدوال، ومدد الشبكة.
/// ممنوع أي عنوان أو رقم اتصال يتكتب تاني جوه شاشة أو ملف تاني.
library;

/// عنوان مشروع سوبابيز (نفس مشروع سحابة).
const supaUrl = 'https://tarcvpgbkznnpsnyxuth.supabase.co';

/// دالة الـapi الواحدة اللي كل التطبيق بيكلمها.
const apiBase = '$supaUrl/functions/v1/api';

/// كل نداء بيتثبت على منطقة قاعدة البيانات (eu-west-1) بدل أقرب نقطة للمستخدم:
/// الدالة تبقى جانب قاعدة البيانات فزمن الاستجابة يبقى واحد لكل المستخدمين.
/// (query parameter عشان الـCORS — التفاصيل في docs/decisions عند الأدمن.)
const functionRegion = 'eu-west-1';

/// أقصى وقت لنداء واحد قبل ما يتحسب فشل.
const httpTimeout = Duration(seconds: 20);
