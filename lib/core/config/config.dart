/// إعدادات التطبيق في مكان واحد: عنوان الباك اند، منطقة الدوال، ومدد الشبكة.
/// ممنوع أي عنوان أو رقم اتصال يتكتب تاني جوه شاشة أو ملف تاني.
library;

/// عنوان مشروع سوبابيز (نفس مشروع سحابة).
///
/// الافتراضي هو الإنتاج، فالبناء اللايف مابيتغيّرش. قناة الـpreview بتتبني
/// بـ--dart-define=SUPABASE_URL=https://<staging>.supabase.co عشان ماتلمسش
/// بيانات الإنتاج.
const supaUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://tarcvpgbkznnpsnyxuth.supabase.co',
);

/// دالة الـapi الواحدة اللي كل التطبيق بيكلمها.
const apiBase = '$supaUrl/functions/v1/api';

/// كل نداء بيتثبت على منطقة قاعدة البيانات (eu-west-1) بدل أقرب نقطة للمستخدم:
/// الدالة تبقى جانب قاعدة البيانات فزمن الاستجابة يبقى واحد لكل المستخدمين.
/// (query parameter عشان الـCORS — التفاصيل في docs/decisions عند الأدمن.)
const functionRegion = 'eu-west-1';

/// أقصى وقت لنداء واحد قبل ما يتحسب فشل.
const httpTimeout = Duration(seconds: 20);

/// القراءات (GET) مابتحملش ٢٠ ثانية: المندوب واقف مستني، والسيرفر عادةً بيرد
/// في أقل من ثانيتين. ١٢ ثانية سقف كفاية، وإعادة المحاولة على الـtimeout ممنوعة
/// (api.dart) فالسقف ده هو أقصى انتظار فعلي.
const httpReadTimeout = Duration(seconds: 12);
