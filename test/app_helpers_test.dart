import 'package:flutter_test/flutter_test.dart';
import 'package:mms/main.dart';

void main() {
  group('MMS date and amount helpers', () {
    test('monthKey returns a stable year-month key', () {
      expect(monthKey(DateTime(2026, 11, 30)), '2026-11');
    });

    test('money formats two decimal places', () {
      expect(money(12), '৳12.00');
      expect(money(12.5), '৳12.50');
    });

    test('dateText formats ISO dates for display', () {
      expect(dateText('2026-11-30'), '30 Nov 2026');
    });
  });
}
