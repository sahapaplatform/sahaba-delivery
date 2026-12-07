import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';

/// سطر صنف واحد: "٢× شاورما (كبير) - بدون بصل".
String itemLine(dynamic i) =>
    '${i['qty']}× ${i['name']}${'${i['variant'] ?? ''}'.isNotEmpty ? ' (${i['variant']})' : ''}${'${i['notes'] ?? ''}'.isNotEmpty ? ' - ${i['notes']}' : ''}';

/// أول ٣ أصناف في سطر واحد لكل واحد؛ الباقي بيفتح في نافذة عشان مفيش حاجة تختفي
/// عن المندوب وهو بيراجع مع التاجر.
List<Widget> orderItems(BuildContext context, List items) {
  final shown = (items.length <= 3 ? items : items.take(2)).toList();
  return [
    const Text(kItemsReview, style: TextStyle(fontWeight: FontWeight.w800, color: kMuted, fontSize: 13)),
    const SizedBox(height: 2),
    for (final i in shown)
      Text(itemLine(i), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
    if (items.length > shown.length)
      InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text(kItemsTitle),
            content: SingleChildScrollView(
                child: Text(items.map(itemLine).join('\n'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text(kOk))],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(moreItems(items.length - shown.length),
              style: const TextStyle(fontWeight: FontWeight.w800, color: kBrand, fontSize: 14)),
        ),
      ),
  ];
}
