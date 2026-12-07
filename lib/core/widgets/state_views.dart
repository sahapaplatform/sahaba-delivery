import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme/app_colors.dart';

/// "بيحاول يتصل…" — الحالة الموحّدة للتحميل في كل شاشة.
class LoadingState extends StatelessWidget {
  final String message;
  const LoadingState({super.key, this.message = kConnecting});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(message, style: const TextStyle(color: kMuted)),
          ]),
        ),
      );
}

/// قايمة فاضية.
class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(16), child: Center(child: Text(text, style: const TextStyle(color: kMuted))));
}
