import 'package:artha/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rupees in Indian grouping, paise only if there are any', () {
    expect(rupees(0), '₹0');
    expect(rupees(450), '₹450');
    expect(rupees(141.5), '₹141.50');
    expect(rupees(1234567), '₹12,34,567');
    expect(rupees(123456.78), '₹1,23,456.78');
    expect(rupees(-5000), '−₹5,000');
  });

  test('short rupees keep the minus', () {
    expect(compactRupees(999), '₹999');
    expect(compactRupees(5000), '₹5.0K');
    expect(compactRupees(150000), '₹1.5L');
    expect(compactRupees(-5000), '−₹5.0K');
  });

  test('amounts as people type them', () {
    expect(parseAmount('450'), 450);
    expect(parseAmount('1,200.50'), 1200.5);
    expect(parseAmount(' ₹ 99 '), 99);
    for (final wrong in ['', 'abc', '0', '-5', '1.2.3', 'NaN', 'Infinity']) {
      expect(parseAmount(wrong), isNull, reason: wrong);
    }
  });
}
