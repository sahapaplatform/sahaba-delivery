import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';

/// شريط تحذير: متاح بس الموقع مش شغال.
class LocationBanner extends StatelessWidget {
  final bool busy;
  final VoidCallback onRetry;
  const LocationBanner({super.key, required this.busy, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: const Color(0xFFFFF4E5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          const Icon(Icons.location_off, size: 18, color: Color(0xFFB26A00)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(kLocationBanner,
                style: TextStyle(fontSize: 12, color: Color(0xFF8A5200), fontWeight: FontWeight.w700)),
          ),
          TextButton(onPressed: busy ? null : onRetry, child: const Text(kRetry, style: TextStyle(fontSize: 12))),
        ]),
      );
}
