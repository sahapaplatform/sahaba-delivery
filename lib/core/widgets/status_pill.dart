import 'package:flutter/material.dart';

/// الشارة الصغيرة الملونة بتاعة الحالات — مكان واحد، مش نسخة في كل شاشة.
Widget statusPill(String label, Color color, {double fontSize = 12}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: fontSize, fontWeight: FontWeight.w700, color: color)),
    );
