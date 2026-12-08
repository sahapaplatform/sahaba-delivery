import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// علامة إن اللي على الشاشة بيانات محفوظة على الجهاز، والتحديث لسه ما وصلش.
///
/// الشاشة مابتقفلش: المندوب بيشوف آخر حالة معروفة بدل شاشة انتظار، بس الأكشن
/// (قبول/تسليم/استلام/تأكيد) مقفول لحد أول رد حي، والأرقام معلّمة إنها قديمة.
class StaleBanner extends StatelessWidget {
  /// نسخة صغيرة تتحط جنب الأرقام (المحفظة) بدل شريط كامل.
  final bool compact;

  const StaleBanner({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: kBrandTint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: kLine),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(strokeWidth: 1.6, color: kMuted),
            ),
            SizedBox(width: 6),
            Text(kUpdating, style: TextStyle(fontSize: 11, color: kMuted)),
          ],
        ),
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: kBrandTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kLine),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2, color: kMuted),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              kCachedNotice,
              style: TextStyle(fontSize: 12, color: kMuted),
            ),
          ),
        ],
      ),
    );
  }
}
