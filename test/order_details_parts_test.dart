import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/utils/format.dart';
import 'package:courier/features/history/presentation/order_details_page.dart';

/// عيب رقمي اتشاف على اللايف في أوردر #355: الكارت كان بيعرض 5 + 28 + 6 = 39
/// والإجمالي 59، لأن رسم الأوردر (20) مكانش بيتعرض خالص. القاعدة: البنود
/// المعروضة تجمع على الإجمالي بالحرف، ومفيش بند مخفي.
void main() {
  testWidgets('بنود أجر المندوب في تفاصيل الطلب تجمع على الإجمالي ومفيش بند مخفي', (tester) async {
    final order = <String, dynamic>{
      'order_number': 355,
      'store_name': 'مطعم تجربة',
      'courier_fee': 59.00,
      'payment_method': 'cash',
      'courier_pay': {
        'parts': <String, dynamic>{
          'order_fee': 20,
          'pickup_fee': 5,
          'delivery_fee': 28,
          'pickup_distance': 6,
          'return_distance': 0,
          'delivery_distance': 0,
        },
      },
    };
    await tester.pumpWidget(MaterialApp(home: OrderDetailsPage(order)));
    await tester.pump();

    // الإجمالي زي ما هو من السيرفر.
    expect(find.text(money(59.0)), findsOneWidget);

    // كل جزء أكبر من صفر لازم يبان بقيمته — رسم الأوردر كان الناقص.
    expect(find.text(kHistoryOrderFee), findsOneWidget, reason: 'رسم الأوردر جزء من الأجر ولازم يبان');
    expect(find.text(money(20)), findsOneWidget);
    expect(find.text(kHistoryPickupFee), findsOneWidget);
    expect(find.text(money(5)), findsOneWidget);
    expect(find.text(kHistoryDeliveryFee), findsOneWidget);
    expect(find.text(money(28)), findsOneWidget);
    expect(find.text(kHistoryPickupDistance), findsOneWidget);
    expect(find.text(money(6)), findsOneWidget);

    // الأجزاء الصفرية مابتتعرضش، وصفر مايزوّدش حاجة على المجموع.
    expect(find.text(kHistoryReturnDistance), findsNothing);
    expect(find.text(kHistoryDeliveryDistance), findsNothing);
  });
}
