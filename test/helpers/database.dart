import 'package:artha/core/database/database_helper.dart';
import 'package:artha/core/models/transaction_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The real database code on an empty SQLite database in memory.
///
/// SQLCipher only exists for phones, so the encryption itself is not tested.
DatabaseHelper emptyDatabase({bool exists = true}) => DatabaseHelper.forTest(
      () => databaseFactoryFfiNoIsolate.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: DatabaseHelper.createTables,
          singleInstance: false, // a new one for each test
        ),
      ),
      exists: exists,
    );

/// A payment with invented values, for tests that need only some of them.
TransactionModel payment({
  String merchant = 'Swiggy',
  double amount = 450,
  String category = 'Food',
  String type = 'debit',
  DateTime? date,
  String source = 'sms',
  String? rawSms = 'a message',
  String? account = '1234',
  String? upiRef,
}) =>
    TransactionModel(
      merchant: merchant,
      amount: amount,
      category: category,
      type: type,
      date: date ?? DateTime(2026, 12, 5, 13, 22),
      source: source,
      rawSms: rawSms,
      account: account,
      upiRef: upiRef,
    );
