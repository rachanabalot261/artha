import 'package:artha/core/models/category_model.dart';
import 'package:artha/services/merchant_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shops get the category that people expect', () {
    const examples = {
      'Food': ['Swiggy', 'ZOMATO LTD', 'Dominos Pizza', 'KFC', 'Blinkit'],
      'Transport': ['Uber India', 'Ola', 'IRCTC', 'City Metro', 'HPCL Pump'],
      'Entertainment': ['Netflix', 'Spotify India', 'Night Owl Cinema'],
      'Shopping': ['Amazon', 'Flipkart', 'Myntra', 'Old Town Mall'],
      'Health': ['Apollo Pharmacy', 'City Hospital', 'Dr Example'],
      'Utilities': ['Airtel Prepaid', 'Jio', 'BESCOM', 'Tata Power'],
      'Education': ['City School', 'Udemy'],
      'Rent': ['House Rent', 'Boys Hostel'],
      'Subscriptions': ['Google Play', 'Amazon Prime', 'YouTube'],
      'Transfer': ['CRED Club', 'SBI Card'],
      'Other': ['Asha K', 'Unknown', ''],
    };
    examples.forEach((category, names) {
      for (final name in names) {
        expect(categoryOf(name), category, reason: name);
      }
      expect(CategoryModel.byName(category).name, category);
    });
  });

  test('a short word inside a longer one does not count', () {
    expect(categoryOf('Cola Company'), 'Other', reason: 'not Ola');
    expect(categoryOf('Credence Systems'), 'Other', reason: 'not CRED');
    expect(categoryOf('Drona Traders'), 'Other', reason: 'not Dr');
    expect(categoryOf('Steamline Tools'), 'Other', reason: 'not Steam');
    expect(categoryOf('Small Works'), 'Other', reason: 'not mall');
  });

  test('an unknown category looks like "Other"', () {
    expect(CategoryModel.byName('Pets').name, 'Other');
  });
}
