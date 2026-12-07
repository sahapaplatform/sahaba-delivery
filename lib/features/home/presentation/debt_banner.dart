import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// شريط المديونية: أصفر تحذير عند −٣٠٠، وأحمر قفل عند −٥٠٠.
/// مش مودال ومش بيحجب الشغل — الحالة جاية من السيرفر (`debt_warning` / `debt_blocked`).
class DebtBanner extends StatelessWidget {
  final bool blocked;
  const DebtBanner({super.key, required this.blocked});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: blocked ? kDangerTint : kWarnBg,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          Icon(blocked ? Icons.block : Icons.warning_amber_rounded,
              size: 18, color: blocked ? kDanger : kWarnIcon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              blocked ? kDebtBlocked : kDebtWarning,
              style: TextStyle(
                fontSize: 12,
                color: blocked ? kDanger : kWarnText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ]),
      );
}
