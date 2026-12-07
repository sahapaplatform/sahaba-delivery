import 'package:shared_preferences/shared_preferences.dart';

/// `pay_store_<id>` هو المبلغ اللي المندوب هيدفعه للتاجر وقت الاستلام. ليه لازمة بس
/// وهو معاه الطلب شغال. أول ما الطلب يخلص (تسليم/إلغاء/إرجاع) الرقم ده بيتمسح من
/// الجهاز، عشان مايفضلش محفوظ على الموبايل من غير سبب.
const _prefix = 'pay_store_';

/// بيمسح كل المبالغ ما عدا الطلب المفتوح. null معناها مفيش طلب مفتوح.
Future<void> prunePayStore(String? keepOrderId) async {
  final p = await SharedPreferences.getInstance();
  for (final k in p.getKeys().where((k) => k.startsWith(_prefix)).toList()) {
    if (keepOrderId == null || k != '$_prefix$keepOrderId') await p.remove(k);
  }
}

/// مسح مبلغ طلب واحد (بعد التسليم أو الإرجاع).
Future<void> forgetPayStore(String orderId) async {
  final p = await SharedPreferences.getInstance();
  await p.remove('$_prefix$orderId');
}

/// مبلغ التاجر المحفوظ لطلب مفتوح، أو null.
Future<String?> readPayStore(String orderId) async {
  final p = await SharedPreferences.getInstance();
  return p.getString('$_prefix$orderId');
}

/// تخزين الرقم الخام (مش نص منسق) عشان يفضل قابل للتحويل لرقم بعد كده.
Future<void> writePayStore(String orderId, String raw) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('$_prefix$orderId', raw);
}
