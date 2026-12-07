import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// عنوان قسم صغير جوه أي تاب.
class SectionHead extends StatelessWidget {
  final String text;
  const SectionHead(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kMuted)),
      );
}
