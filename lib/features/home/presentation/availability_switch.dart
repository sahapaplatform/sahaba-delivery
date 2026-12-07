import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// سويتش الاستلام في الأب بار. مقفول طول ما فيه عرض أو طلب.
class AvailabilitySwitch extends StatelessWidget {
  final bool available;
  final bool locked;
  final bool busy;
  final ValueChanged<bool> onChanged;
  final VoidCallback onLockedTap;

  const AvailabilitySwitch({
    super.key,
    required this.available,
    required this.locked,
    required this.busy,
    required this.onChanged,
    required this.onLockedTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: !locked || busy ? null : onLockedTap,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(available ? kAvailable : kNotAvailable,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: available ? kBrand : kMuted)),
          Transform.scale(scale: 0.75, child: Switch(value: available, onChanged: locked ? null : onChanged)),
        ]),
      );
}
