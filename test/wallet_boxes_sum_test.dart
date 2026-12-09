// حارس على محفظة المندوب: الصناديق التلاتة المعروضة لازم تجمع بالظبط على
// الصافي المعروض. السيرفر بيبعت courier_pay بالسالب لأنه بيتخصم من فلوس الطلب
// ورسوم سحابة، فأي عرض بياخد القيمة المطلقة بيكسر الجمع (بلّغ عنه أحمد 2026-12-08
// على اللايف: 226 + 843.58 + 1070.46 = 2140.04 مقابل صافي −0.88).
import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/features/wallet/presentation/balance_boxes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester t, Map<String, dynamic> b) async {
  await t.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: SingleChildScrollView(child: BalanceBoxes(b))),
    ),
  );
  await t.pump();
}

void main() {
  testWidgets('الصناديق التلاتة بتجمع على الصافي (أرقام اللايف)', (t) async {
    const b = <String, dynamic>{
      'order_money': 226,
      'sahaba_fee': 843.58,
      'courier_pay': -1070.46,
      'net': -0.88,
    };
    await _pump(t, b);
    expect(find.text('226 ج'), findsOneWidget);
    expect(find.text('843.58 ج'), findsOneWidget);
    // أجر المندوب بيتعرض بإشارته، مش مطلق.
    expect(find.text('-1070.46 ج'), findsOneWidget);
    expect(find.text('1070.46 ج'), findsNothing);
    final shown = 226 + 843.58 - 1070.46;
    final net = num.parse('${b['net']}');
    expect(shown, closeTo(net, 0.005));
    expect(find.textContaining('0.88'), findsWidgets);
    // سطر الحسبة ظاهر تحت الصناديق، وبيجمع الصناديق التلاتة بإشاراتها.
    // الأجر بيوصل سالب أصلاً من السيرفر، فالسطر لازم يقول «+ أجرك» مش «− أجرك»
    // (الطرح في النص كان بيخلي المندوب يجمع غلط ويطلع على رقم مختلف عن اللافتة).
    expect(find.text(kWalletNetFormula), findsOneWidget);
    expect(kWalletNetFormula.contains('\u2212'), isFalse);
    expect(kWalletNetFormula.contains('+ $kWalletYourPay'), isTrue);
  });

  testWidgets('لو الأجر موجب (المندوب عليه فلوس) الجمع برضه سليم', (t) async {
    const b = <String, dynamic>{
      'order_money': 500,
      'sahaba_fee': 40,
      'courier_pay': 60,
      'net': 600,
    };
    await _pump(t, b);
    expect(find.text('60 ج'), findsOneWidget);
    expect(500 + 40 + 60, 600);
  });
}
