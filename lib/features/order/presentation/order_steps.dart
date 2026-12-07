import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// شريحة خطوة في رأس البانل: استلام / توصيل.
Widget stepChip(String label, {required bool done, required bool current}) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
        decoration: BoxDecoration(
          color: current ? kBrand : (done ? kBrandTint : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: current || done ? kBrand : kLine),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(done ? Icons.check_circle : Icons.circle_outlined, size: 16, color: current ? Colors.white : kBrand),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: current ? Colors.white : kInk)),
        ]),
      ),
    );
