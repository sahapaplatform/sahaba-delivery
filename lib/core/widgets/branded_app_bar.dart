import 'package:flutter/material.dart';

/// الـAppBar الموحّد: لوجو سحابة جانب عنوان الشاشة.
PreferredSizeWidget brandedAppBar(String title, {PreferredSizeWidget? bottom}) {
  return AppBar(
    title: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/logo.webp', height: 30),
        const SizedBox(width: 10),
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
      ],
    ),
    bottom: bottom,
  );
}
