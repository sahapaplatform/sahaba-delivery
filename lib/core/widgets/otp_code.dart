import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

/// Code entry as one box per digit. The digits are typed into a single hidden
/// field, so paste, backspace and moving to the next box work on their own.
///
/// الصندوق المرسوم بيتقري لقارئ الشاشة («الرقم الأول: ٥»)، وفوقه حقل إدخال حقيقي
/// شفاف بصريًا — مش جوّه `Opacity` صفر، لأن الطبقة الشفافة بالكامل بتشيل الحقل من
/// شجرة الـsemantics ومن عناصر الإدخال، فمحدش يقدر يكتب الكود (لا قارئ شاشة ولا كيبورد).
class OtpCode extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final double k;
  final FocusNode? focusNode;
  final ValueChanged<String>? onFilled;

  /// اسم الحقل اللي قارئ الشاشة بيقوله (كود التفعيل / كود الاستلام).
  final String semanticsLabel;
  const OtpCode({
    super.key,
    required this.controller,
    required this.length,
    this.k = 1,
    this.focusNode,
    this.onFilled,
    this.semanticsLabel = kOtpFieldLabel,
  });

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
    if (widget.onFilled != null && t.length == widget.length)
      widget.onFilled!(t);
  }

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: widget.controller,
    builder: (context, v, _) {
      final t = v.text;
      return Stack(
        fit: StackFit.expand,
        children: [
          // على الموبايل الخانات بتتمدّ على العرض المتاح زي الأول بالحرف (الجولدنج
          // ثابت)، وعلى الشاشات الواسعة بتاخد عرض ثابت في النص بدل ما تطلع بره الشاشة.
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 400;
              // كل صندوق بيتقري لوحده: اسمه + الرقم اللي فيه (أو «فاضي»).
              Widget box(int i) => Semantics(
                label: otpDigitLabel(i),
                value: i < t.length ? t[i] : kOtpDigitEmpty,
                excludeSemantics: true,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i < t.length ? kBrandTint : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: i == t.length ? kBrand : kLine,
                      width: i == t.length ? 2 : 1,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6 * widget.k),
                      child: Text(
                        i < t.length ? t[i] : '',
                        style: TextStyle(
                          fontSize: 22 * widget.k,
                          fontWeight: FontWeight.w800,
                          color: kInk,
                        ),
                      ),
                    ),
                  ),
                ),
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: wide
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) SizedBox(width: 8 * widget.k),
                    if (wide)
                      SizedBox(width: 46 * widget.k, child: box(i))
                    else
                      Expanded(child: box(i)),
                  ],
                ],
              );
            },
          ),
          // حقل إدخال حقيقي: عنصر إدخال فعلي في الصفحة — كيبورد فيزيائي، ولوحة أرقام
          // على الموبايل، وقارئ شاشة بيلاقيه باسمه. شفاف بصريًا (النص والمؤشر والإطار)
          // والصناديق اللي تحته هي اللي بترسم الأرقام. مفيش Opacity هنا بالمرة: أي طبقة
          // شفافة بالكامل كانت بتشيل الحقل من شجرة الـsemantics ومن عناصر الإدخال.
          TextField(
            controller: widget.controller,
            focusNode: _focus,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            showCursor: false,
            cursorColor: Colors.transparent,
            cursorWidth: 0,
            maxLength: widget.length,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(widget.length),
            ],
            style: const TextStyle(color: Colors.transparent),
            decoration: InputDecoration(
              labelText: widget.semanticsLabel,
              labelStyle: const TextStyle(color: Colors.transparent),
              // الثيم بيعبّي الحقول بالأبيض وبيرسم إطار مدوّر؛ الحقل هنا لازم
              // ميرسمش أي حاجة فوق الصناديق، فكل حالات الإطار بتبقى none.
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              filled: false,
              counterText: '',
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      );
    },
  );
}
