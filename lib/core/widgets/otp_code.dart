import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

/// إدخال الكود كصندوق لكل رقم — **كل صندوق حقل إدخال حقيقي**.
///
/// قبل كده كانت الصناديق مرسومة وحقل واحد شفاف بيتحط فوقها في `Stack`؛ الحقل ده
/// كان بيطلع بره الشاشة في شاشة الطلب (جوه `FittedBox`/`ListView`) والكتابة
/// مكانتش بتوصل. دلوقتي مفيش حقل مخفي: كل صندوق `TextField` بعرضه وحدوده،
/// فالمكان اللي بيتكتب فيه هو نفسه اللي بيتشاف، وقارئ الشاشة بيلاقي أربع حقول
/// بأسماء واضحة («الرقم الأول»…).
class OtpCode extends StatefulWidget {
  final TextEditingController controller;
  final int length;
  final double k;
  final FocusNode? focusNode;
  final ValueChanged<String>? onFilled;

  /// اسم الحقل اللي قارئ الشاشة بيقوله (كود التفعيل / كود الاستلام).
  final String semanticsLabel;

  /// حدود الصندوق اللي عليه الدور تبقى هادية: ١ بكسل بلون أفتح بدل ٢ بكسل براند.
  /// في شاشة التفعيل الصندوق الأول بيتحدد من أول لحظة، والحد التقيل هناك كان
  /// بيتقري كأن الحقل واخد focus والكيبورد فاتح. في شاشة الطلب بيفضل التقيل:
  /// المندوب بيكتب وهو شايف الطلب ومحتاج يعرف مكان الكتابة بسرعة.
  final bool softCurrent;
  const OtpCode({
    super.key,
    required this.controller,
    required this.length,
    this.k = 1,
    this.focusNode,
    this.onFilled,
    this.semanticsLabel = kOtpFieldLabel,
    this.softCurrent = false,
  });

  @override
  State<OtpCode> createState() => _OtpCodeState();
}

class _OtpCodeState extends State<OtpCode> {
  late final List<TextEditingController> _box;
  late final List<FocusNode> _nodes;

  /// بنمنع اللفة: تغيير صندوق بيحدّث الـcontroller، والـcontroller بيرجع يحدّث الصناديق.
  bool _sync = false;

  @override
  void initState() {
    super.initState();
    _box = List.generate(widget.length, (_) => TextEditingController());
    _nodes = List.generate(widget.length, (_) => FocusNode());
    for (var i = 0; i < widget.length; i++) {
      final at = i;
      _box[i].addListener(() => _onBox(at));
    }
    widget.controller.addListener(_fromOutside);
    _fill(widget.controller.text);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_fromOutside);
    for (final c in _box) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _typed => _box.map((c) => c.text).join();

  void _fill(String text) {
    _sync = true;
    for (var i = 0; i < widget.length; i++) {
      final d = i < text.length ? text[i] : '';
      if (_box[i].text != d) _box[i].text = d;
    }
    _sync = false;
  }

  void _fromOutside() {
    if (_sync) return;
    _fill(widget.controller.text);
    final t = widget.controller.text;
    if (widget.onFilled != null && t.length == widget.length)
      widget.onFilled!(t);
  }

  void _onBox(int i) {
    if (_sync) return;
    final raw = _box[i].text.replaceAll(RegExp(r'\D'), '');
    _sync = true;
    if (raw.isEmpty) {
      // مسح الرقم من الصندوق
      if (_box[i].text.isNotEmpty) _box[i].text = '';
    } else if (raw.length > 1) {
      // لصق أو كتابة سريعة: وزّع الأرقام من الصندوق ده ورا بعضها
      for (var j = 0; j < raw.length && i + j < widget.length; j++) {
        _box[i + j].text = raw[j];
      }
      _nodes[(i + raw.length).clamp(0, widget.length - 1)].requestFocus();
    } else {
      if (_box[i].text != raw) _box[i].text = raw;
      _box[i].selection = const TextSelection.collapsed(offset: 1);
      if (i + 1 < widget.length) _nodes[i + 1].requestFocus();
    }
    _sync = false;
    final typed = _typed;
    if (widget.controller.text != typed) widget.controller.text = typed;
    if (widget.onFilled != null && typed.length == widget.length)
      widget.onFilled!(typed);
  }

  /// باك سبيس في صندوق فاضي بيرجع للصندوق اللي قبله ويمسحه.
  KeyEventResult _keys(int i, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey != LogicalKeyboardKey.backspace)
      return KeyEventResult.ignored;
    if (_box[i].text.isNotEmpty || i == 0) return KeyEventResult.ignored;
    _nodes[i - 1].requestFocus();
    _box[i - 1].text = '';
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.semanticsLabel,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.length; i++) ...[
          if (i > 0) SizedBox(width: 8 * widget.k),
          Expanded(child: _boxField(i)),
        ],
      ],
    ),
  );

  Widget _boxField(int i) {
    final filled = _box[i].text.isNotEmpty;
    final current = filled ? false : _firstEmpty == i;
    final side = BorderSide(
      color: current ? (widget.softCurrent ? kBrandLine : kBrand) : kLine,
      width: current && !widget.softCurrent ? 2 : 1,
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: side,
    );
    return Semantics(
      label: otpDigitLabel(i),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, e) => _keys(i, e),
        child: TextField(
          controller: _box[i],
          focusNode: _nodes[i],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          textInputAction: i + 1 < widget.length
              ? TextInputAction.next
              : TextInputAction.done,
          // مفيش حد لعدد الحروف هنا: لو المستخدم لصق الكود كله في صندوق واحد
          // التوزيع بيحصل في _onBox. الحد هنا كان بيقطع اللصق على أول رقم.
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(
            fontSize: 22 * widget.k,
            fontWeight: FontWeight.w800,
            color: kInk,
          ),
          decoration: InputDecoration(
            counterText: '',
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 14 * widget.k),
            filled: true,
            fillColor: filled ? kBrandTint : Colors.white,
            border: border,
            enabledBorder: border,
            focusedBorder: border,
            disabledBorder: border,
          ),
        ),
      ),
    );
  }

  int get _firstEmpty {
    for (var i = 0; i < widget.length; i++) {
      if (_box[i].text.isEmpty) return i;
    }
    return widget.length - 1;
  }
}
