/// تنسيق التواريخ والأرقام في مكان واحد. المبالغ في format.dart بتاعة الأدمن
/// وبتتنقل هنا مع فيتشر الطلب (money موجودة دلوقتي في home.dart لحد الريباس).

const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

/// وقت من السيرفر -> وقت محلي، أو null لو القيمة فاضية/مش وقت.
DateTime? parseTime(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();

/// الساعة:دقيقة بنظام 24 ساعة.
String hhmm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// اليوم والشهر بالعربي (مثال: 7 ديسمبر).
String dayMonth(DateTime d) => '${d.day} ${_months[d.month - 1]}';
