import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier/api.dart';
import 'package:courier/screens/home.dart' show money;
import 'package:courier/theme.dart';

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
}
