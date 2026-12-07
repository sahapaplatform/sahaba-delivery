import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Code entry as one box per digit. The digits are typed into a single hidden
/// field, so paste, backspace and moving to the next box work on their own.
class OtpCode extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final double k;
  final FocusNode? focusNode;
  final ValueChanged<String>? onFilled;
  const OtpCode({super.key, required this.controller, required this.length, this.k = 1, this.focusNode, this.onFilled});

  @override
  State<OtpCode> createState() => _OtpCodeState();
}

class _OtpCodeState extends State<OtpCode> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  // Keep the caret at the end so backspace always removes the last digit.
  void _changed() {
    final t = widget.controller.text;
    final sel = widget.controller.selection;
    if (sel.start != t.length || sel.end != t.length) {
      widget.controller.selection = TextSelection.collapsed(offset: t.length);
    }
    if (widget.onFilled != null && t.length == widget.length) widget.onFilled!(t);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.controller,
        builder: (context, v, _) {
          final t = v.text;
          return Stack(fit: StackFit.expand, children: [
            // على الموبايل الخانات بتتمدّ على العرض المتاح زي الأول بالحرف (الجولدنج
            // ثابت)، وعلى الشاشات الواسعة بتاخد عرض ثابت في النص بدل ما تطلع بره الشاشة.
            LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth > 400;
              Widget box(int i) => Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i < t.length ? kBrandTint : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: i == t.length ? kBrand : kLine, width: i == t.length ? 2 : 1),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6 * widget.k),
                        child: Text(i < t.length ? t[i] : '',
                            style: TextStyle(fontSize: 22 * widget.k, fontWeight: FontWeight.w800, color: kInk)),
                      ),
                    ),
                  );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: wide ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) SizedBox(width: 8 * widget.k),
                    if (wide) SizedBox(width: 46 * widget.k, child: box(i)) else Expanded(child: box(i)),
                  ],
                ],
              );
            }),
            // اللمس في أي مكان بيركّز الحقل المخفي، حتى لو الحقل نفسه مالوش مساحة.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _focus.requestFocus(),
              child: const SizedBox.expand(),
            ),
            // The real field sits invisible on top: taps focus it, paste and backspace just work.
            Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                showCursor: false,
                maxLength: widget.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(widget.length)],
                decoration: const InputDecoration(border: InputBorder.none, counterText: '', isCollapsed: true),
                style: const TextStyle(color: Colors.transparent),
              ),
            ),
          ]);
        },
      );
}
