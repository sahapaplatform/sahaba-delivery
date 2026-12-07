import 'package:courier/app/theme.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/widgets/otp_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// حقل الكود لازم يتقري ويشتغل مع قارئ الشاشة: كل صندوق بيقول اسمه والرقم اللي
/// فيه، والحقل الحقيقي (الشفاف) لازم يكون في شجرة الـsemantics عشان الكتابة توصل.
void main() {
  testWidgets('صناديق الكود والحقل الشفاف مقروءين لقارئ الشاشة', (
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
              child: OtpCode(controller: controller, length: 6),
            ),
          ),
        ),
      ),
    );

    // كل صندوق ليه اسمه، والفاضي بيقول «فاضي».
    for (var i = 0; i < 6; i++) {
      final f = find.bySemanticsLabel(otpDigitLabel(i));
      expect(
        f,
        findsOneWidget,
        reason: 'الصندوق ${i + 1} مالوش اسم لقارئ الشاشة',
      );
      expect(tester.getSemantics(f).value, kOtpDigitEmpty);
    }

    // الحقل الشفاف نفسه ظاهر للـsemantics باسمه.
    expect(find.bySemanticsLabel(kOtpFieldLabel), findsOneWidget);

    // لما الأرقام تتكتب، كل صندوق بيقول الرقم اللي فيه.
    controller.text = '12';
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel(otpDigitLabel(0))).value,
      '1',
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(otpDigitLabel(1))).value,
      '2',
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(otpDigitLabel(2))).value,
      kOtpDigitEmpty,
    );

    handle.dispose();
  });
}
