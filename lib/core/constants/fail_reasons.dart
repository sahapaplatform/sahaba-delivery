import 'app_strings.dart';

/// سبب فشل الطلب: [code] اللي بيتبعت للسيرفر بالحرف، و[label] اللي المندوب بيشوفه.
/// السبب إجباري لأنه هو اللي بيحدد مين يتحمّل رحلة الإرجاع (عميل/متجر/سحابة).
class FailReason {
  final String code;
  final String label;
  const FailReason(this.code, this.label);
}

const kFailReasons = <FailReason>[
  FailReason('customer_no_answer', kFailReasonNoAnswer),
  FailReason('customer_refused', kFailReasonRefused),
  FailReason('wrong_address', kFailReasonWrongAddress),
  FailReason('store_closed', kFailReasonStoreClosed),
  FailReason('store_problem', kFailReasonStoreProblem),
  FailReason('other', kFailReasonOther),
];
