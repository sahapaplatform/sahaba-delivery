/// تنسيق التواريخ والأرقام والمبالغ في مكان واحد (نفس أسماء الأدمن).
library;

const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

/// وقت من السيرفر -> وقت محلي، أو null لو القيمة فاضية/مش وقت.
DateTime? parseTime(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();

/// الساعة:دقيقة بنظام 24 ساعة.
String hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// اليوم والشهر بالعربي (مثال: 7 ديسمبر).
String dayMonth(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// المبلغ بالجنيه: "12 ج" / "12.50 ج". الرقم اللي مش رقم بيتعرض 0.
String money(dynamic v) {
  var n = num.tryParse('$v') ?? 0;
  if (n == 0) n = 0; // avoid "-0"
  final s = n.toStringAsFixed(2);
  return '${s.endsWith('.00') ? s.substring(0, s.length - 3) : s} ج';
}
