import 'package:flutter/material.dart';

import '../../../core/widgets/otp_code.dart';

/// صناديق الكود + زرار التأكيد. نفس الشكل في الاستلام والتسليم والإرجاع.
class OrderCodeBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String button;
  final bool enabled;
  final bool busy;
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
  });

  @override
  Widget build(BuildContext context) {
    final boxes = Semantics(
      label: hint,
      child: OtpCode(controller: controller, length: 4, k: k),
    );
    final col = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (fillMode)
        Expanded(
          child: LayoutBuilder(builder: (c, b) {
            final h = b.maxHeight < 56 * k ? b.maxHeight : 56 * k;
            return Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(width: b.maxWidth, height: h, child: boxes),
            );
          }),
        )
      else
        SizedBox(height: 52 * k, child: boxes),
      const SizedBox(height: 8),
      SizedBox(
        height: 46 * k,
        child: FilledButton(
            onPressed: busy || !enabled ? null : onGo,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(button, maxLines: 1))),
      ),
    ]);
    return fillMode ? Expanded(flex: 2, child: col) : col;
  }
}
