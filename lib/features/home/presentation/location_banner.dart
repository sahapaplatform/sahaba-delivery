import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';

/// شريط تحذير: متاح بس الموقع مش شغال.
///
/// [onOpenSettings] بيتحط بس لما إذن الموقع يبقى مقفول نهائيًا من النظام: ساعتها
/// مفيش دايلوج إذن بيظهر تاني، فالمندوب محتاج يفتح إعدادات التطبيق بنفسه.
class LocationBanner extends StatelessWidget {
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback? onOpenSettings;

  /// إذن الموقع نفسه هو المشكلة: النص بيتكلم عن الإذن. غير كده السبب في القراية
  /// (إشارة ضعيفة أو مفيش قراية)، والنص بيقول كده بدل ما يبعت المندوب يدوّر على
  /// إذن شغال أصلاً.
  final bool permissionBlocked;
  const LocationBanner({
    super.key,
    required this.busy,
    required this.onRetry,
    this.onOpenSettings,
    this.permissionBlocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Expanded(
      child: Text(
        permissionBlocked ? kLocationBanner : kLocationWeakBanner,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF8A5200),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final retry = TextButton(
      onPressed: busy ? null : onRetry,
      child: const Text(kRetry, style: TextStyle(fontSize: 12)),
    );

    // زرار واحد: سطر واحد زي ما هو. زرارين: الزراير تحت النص في Wrap، عشان
    // مايحصلش overflow على شاشة ضيقة أو مع تكبير خط النظام.
    final body = onOpenSettings == null
        ? Row(
            children: [
              const Icon(
                Icons.location_off,
                size: 18,
                color: Color(0xFFB26A00),
              ),
              const SizedBox(width: 8),
              text,
              retry,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_off,
                    size: 18,
                    color: Color(0xFFB26A00),
                  ),
                  const SizedBox(width: 8),
                  text,
                ],
              ),
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    onPressed: busy ? null : onOpenSettings,
                    child: const Text(
                      kOpenSettings,
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  retry,
                ],
              ),
            ],
          );

    return Container(
      width: double.infinity,
      color: const Color(0xFFFFF4E5),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: body,
    );
  }
}
