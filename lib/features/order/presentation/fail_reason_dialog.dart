import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/fail_reasons.dart';
import '../../../core/theme/app_colors.dart';

/// اختيار سبب الفشل. بترجع كود السبب، أو null لو المندوب قفل.
/// مفيش تأكيد من غير سبب: السبب هو اللي بيحدد مين يتحمّل رحلة الإرجاع.
Future<String?> showFailReasonDialog(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const FailReasonDialog(),
    );

class FailReasonDialog extends StatefulWidget {
  const FailReasonDialog({super.key});

  @override
  State<FailReasonDialog> createState() => _FailReasonDialogState();
}

class _FailReasonDialogState extends State<FailReasonDialog> {
  String? _picked;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(kFailReasonTitle),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            kFailReasonBody,
            style: TextStyle(fontSize: 13, color: kMuted),
          ),
          const SizedBox(height: 6),
          RadioGroup<String>(
            groupValue: _picked,
            onChanged: (v) => setState(() => _picked = v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final r in kFailReasons)
                  RadioListTile<String>(
                    value: r.code,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    title: Text(r.label, style: const TextStyle(fontSize: 14)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(kCancel),
      ),
      FilledButton(
        onPressed: _picked == null
            ? null
            : () => Navigator.pop(context, _picked),
        child: const Text(kFailReasonConfirm),
      ),
    ],
  );
}
