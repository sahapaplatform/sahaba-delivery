import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/network/api_error.dart';
import 'package:courier/features/order/domain/order_repo.dart';
import 'package:courier/features/order/presentation/fail_reason_dialog.dart';
import 'package:courier/features/order/state/order_cubit.dart';

import 'shots/fixtures.dart';

/// fake بيسجّل السبب المبعوت، ويقدر يرمي خطأ من السيرفر.
class FakeOrderRepo implements OrderRepo {
  String? reason;
  Object? throws;
  int calls = 0;

  @override
  Future<void> fail(
    String id, {
    required String reason,
    double? lat,
    double? lng,
  }) async {
    calls++;
    this.reason = reason;
    if (throws != null) throw throws!;
  }

  @override
  Future<Map<String, dynamic>> verify(
    String id,
    String purpose,
    String code, {
    double? lat,
    double? lng,
  }) => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> returnOrder(String id, String code) =>
      throw UnimplementedError();

  @override
  Future<void> storeProblem(String id, String note) =>
      throw UnimplementedError();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('السبب المختار بيتبعت للسيرفر بالحرف', () async {
    final repo = FakeOrderRepo();
    final cubit = OrderCubit(order: sampleOrder(), repo: repo);
    expect(await cubit.fail('customer_refused'), FailOutcome.sent);
    expect(repo.reason, 'customer_refused');
    expect(cubit.state.info, kFailSent);
    await cubit.close();
  });

  test('FAIL_REASON_REQUIRED بيرجّعنا للاختيار من غير رسالة خام', () async {
    final repo = FakeOrderRepo()..throws = ApiError('FAIL_REASON_REQUIRED');
    final cubit = OrderCubit(order: sampleOrder(), repo: repo);
    expect(await cubit.fail('other'), FailOutcome.reasonRequired);
    expect(cubit.state.message, kFailReasonRequired);
    await cubit.close();
  });

  test('INVALID_STATUS_TRANSITION بيقول الطلب مش قابل للفشل ويحدّث', () async {
    final repo = FakeOrderRepo()
      ..throws = ApiError('INVALID_STATUS_TRANSITION');
    var refreshed = 0;
    final cubit = OrderCubit(
      order: sampleOrder(),
      repo: repo,
      onChanged: () async => refreshed++,
    );
    expect(await cubit.fail('customer_no_answer'), FailOutcome.notAllowed);
    expect(cubit.state.message, kFailNotAllowed);
    expect(refreshed, 1);
    await cubit.close();
  });

  testWidgets('التأكيد معطّل لحد ما يختار سبب، وبيرجع الكود', (t) async {
    String? picked;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () async => picked = await showFailReasonDialog(c),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text(kFailReasonTitle), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, kFailReasonConfirm);
    expect(
      t.widget<FilledButton>(confirm).onPressed,
      isNull,
      reason: 'مفيش تأكيد من غير سبب',
    );

    await t.tap(find.text(kFailReasonRefused));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(confirm).onPressed, isNotNull);

    await t.tap(confirm);
    await t.pumpAndSettle();
    expect(picked, 'customer_refused');
  });
}
