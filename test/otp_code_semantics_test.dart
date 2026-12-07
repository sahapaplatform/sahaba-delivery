import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/widgets/otp_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// كل صندوق في الكود لازم يكون حقل إدخال حقيقي باسم واضح: مكان الكتابة هو نفسه
/// المكان اللي بيتشاف، وقارئ الشاشة بيلاقي الحقول مش نصوص ساكنة.
void main() {
  testWidgets('كل صندوق حقل إدخال حقيقي باسمه، والكتابة بتتوزع عليه', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 54,
              child: OtpCode(controller: controller, length: 4),
            ),
          ),
        ),
      ),
    );

    // أربع حقول إدخال، كل واحد باسمه.
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      expect(
        find.bySemanticsLabel(otpDigitLabel(i)),
        findsOneWidget,
        reason: 'الصندوق ${i + 1} مالوش اسم لقارئ الشاشة',
      );
    }

    // الكتابة في أول صندوق بتتوزع على الصناديق، والـcontroller بياخد الكود كامل.
    await tester.enterText(fields.at(0), '6518');
    await tester.pump();
    expect(controller.text, '6518');
    for (var i = 0; i < 4; i++) {
      expect(
        tester.widget<TextField>(fields.at(i)).controller!.text,
        '6518'[i],
      );
    }

    // وقيمة من بره (controller) بتنزل على الصناديق.
    controller.text = '12';
    await tester.pump();
    expect(tester.widget<TextField>(fields.at(0)).controller!.text, '1');
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '2');
    expect(tester.widget<TextField>(fields.at(2)).controller!.text, '');

    handle.dispose();
  });
}
