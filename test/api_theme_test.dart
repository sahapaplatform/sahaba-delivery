import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier/core/network/api_error.dart';
import 'package:courier/core/utils/format.dart' show money;
import 'package:courier/core/storage/pay_store.dart' show forgetPayStore, prunePayStore;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:courier/core/theme/app_colors.dart';

void main() {
  test('error codes become Arabic the courier can act on', () {
    expect(errText(ApiError('INVALID_CODE')), 'الكود غلط');
    expect(errText(ApiError('FINISH_ORDER_FIRST')), 'خلّص طلبك الحالي الأول');
    expect(errText(ApiError('UNAUTHENTICATED')), 'الجلسة انتهت');
    expect(errText(ApiError('SOMETHING_NEW')), 'حصلت مشكلة، جرّب تاني');
    expect(errText(Exception('boom')), 'مفيش اتصال بالإنترنت');
  });

  test('each order status has its own color, unknown statuses are muted', () {
    expect(statusColor('new'), const Color(0xFFD97706));
    expect(statusColor('confirmed'), const Color(0xFF2563EB));
    expect(statusColor('preparing'), const Color(0xFF7C3AED));
    expect(statusColor('ready'), kBrand);
    expect(statusColor('out_for_delivery'), const Color(0xFF0E7490));
    expect(statusColor('delivered'), const Color(0xFF4B5563));
    expect(statusColor('cancelled'), const Color(0xFFDC2626));
    expect(statusColor('whatever'), kMuted);
  });

  test('money shows the pound sign once and drops a pointless .00', () {
    expect(money(0), '0 ج');
    expect(money(null), '0 ج');
    expect(money(12), '12 ج');
    expect(money('100.00'), '100 ج');
    expect(money(12.5), '12.50 ج');
    expect(money('12.30'), '12.30 ج');
  });

  // 69: what the courier pays the store is only needed while the order is open.
  test('pay_store_<id> is deleted once the order is no longer open', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({
      'pay_store_aaa': '40',
      'pay_store_bbb': '12',
      'rt_refresh': 'keep-me',
    });
    final p = await SharedPreferences.getInstance();
    await prunePayStore('bbb');
    expect(p.getString('pay_store_aaa'), isNull, reason: 'a finished order keeps no amount');
    expect(p.getString('pay_store_bbb'), '12', reason: 'the open order keeps its amount');
    expect(p.getString('rt_refresh'), 'keep-me', reason: 'nothing else is touched');
    await prunePayStore(null);
    expect(p.getString('pay_store_bbb'), isNull, reason: 'no open order means nothing is kept');
    await p.setString('pay_store_ccc', '7');
    await forgetPayStore('ccc');
    expect(p.getString('pay_store_ccc'), isNull, reason: 'delivery removes it straight away');
  });
}
