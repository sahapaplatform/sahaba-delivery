import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/otp_code.dart';

/// صناديق الكود + زرار التأكيد. نفس الشكل في الاستلام والتسليم والإرجاع.
class OrderCodeBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String button;
  final bool enabled;
  final bool busy;

  /// ليه الزرار مقفول. من غير السطر ده المندوب بيشوف زرار ميت ومش عارف السبب.
  final String? reason;
  final bool fillMode;
  final double k;
  final VoidCallback onGo;

  const OrderCodeBox({
    super.key,
    required this.controller,
    required this.hint,
    required this.button,
    required this.onGo,
    required this.k,
    required this.fillMode,
    this.enabled = true,
    this.busy = false,
    this.reason,
  });

  @override
  Widget build(BuildContext context) {
    // مفيش `Semantics` حوالين الحقل: اللفة دي كانت بتدمج الحقل وكل اللي حواليه
    // (الأزرار وصناديق الأرقام) في عقدة واحدة، فقارئ الشاشة مكانش بيلاقي حقل إدخال
    // أصلاً. الحقل نفسه شايل اسمه من `semanticsLabel`، والعنوان مكتوب فوقه.
    final boxes = Semantics(
      container: true,
      explicitChildNodes: true,
      child: OtpCode(
        controller: controller,
        length: 4,
        k: k,
        semanticsLabel: hint,
      ),
    );
    // العنوان مكتوب مش مخفي: من غيره الأربع صناديق بتبان كأنها مستطيلات فاضية.
    final label = Text(
      hint,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11 * k,
        fontWeight: FontWeight.w700,
        color: kMuted,
      ),
    );
    final col = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        label,
        const SizedBox(height: 4),
        SizedBox(height: 52 * k, child: boxes),
        const SizedBox(height: 8),
        SizedBox(
          height: 46 * k,
          child: FilledButton(
            onPressed: busy || !enabled ? null : onGo,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(button, maxLines: 1),
            ),
          ),
        ),
        if (reason != null && !enabled) ...[
          const SizedBox(height: 4),
          Text(
            reason!,
            style: TextStyle(
              fontSize: 11 * k,
              fontWeight: FontWeight.w700,
              color: kDanger,
            ),
          ),
        ],
      ],
    );
    if (!fillMode) return col;
    // في وضع الشاشة الكاملة البلوك بيتصغّر كوحدة واحدة بدل ما يتقص.
    return Expanded(
      flex: 2,
      child: LayoutBuilder(
        builder: (c, b) => Align(
          alignment: Alignment.bottomCenter,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: b.maxWidth, child: col),
          ),
        ),
      ),
    );
  }
}
