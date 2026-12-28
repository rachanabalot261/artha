import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import '../models/category_model.dart';
import '../models/month_totals.dart';
import '../models/transaction_model.dart';
import '../security/key_manager.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._(
      _openEncrypted, () async => databaseExists(await _path()));
  DatabaseHelper._(this._open, this.exists);

  /// For tests: they open a plain SQLite database, SQLCipher needs a phone.
  @visibleForTesting
  DatabaseHelper.forTest(this._open, {bool exists = true})
      : exists = (() async => exists);

  final Future<Database> Function() _open;
  Future<Database>? _db;

  /// Whether there is a database file: false only before the first start.
  final Future<bool> Function() exists;

  /// Opens the database when it is first needed. The queries of a screen start
  /// together, so all of them wait for the same opening.
  Future<Database> get database async {
    final opening = _db ??= _open();
    try {
      return await opening;
    } catch (_) {
      if (identical(_db, opening)) _db = null; // the next query tries again
      rethrow;
    }
  }

  static Future<String> _path() async =>
      join(await getDatabasesPath(), 'artha_secure.db');

  static Future<Database> _openEncrypted() async {
    final path = await _path();
    return openDatabase(
      path,
      version: 1,
      // This line turns on the AES-256 encryption of SQLCipher
      password: await KeyManager.instance
          .getOrCreateKey(databaseExists: await databaseExists(path)),
      onCreate: createTables,
    );
  }

  static Future<void> createTables(Database db, int _) async {
    await db.execute('''
      CREATE TABLE transactions (
        id       INTEGER PRIMARY KEY AUTOINCREMENT,
        merchant TEXT    NOT NULL,
        amount   REAL    NOT NULL,
        category TEXT    NOT NULL,
        type     TEXT    NOT NULL,
        date     TEXT    NOT NULL,
        source   TEXT    NOT NULL,
        raw_sms  TEXT,
        account  TEXT,
        upi_ref  TEXT,
        deleted  INTEGER NOT NULL DEFAULT 0
      )
    ''');
    // Two rows can't have the same reference, whatever the code above does
    await db.execute(
        'CREATE UNIQUE INDEX one_row_per_payment ON transactions (upi_ref)');
    await db.execute('CREATE INDEX by_date ON transactions (date)');
  }

  // ─── INSERT ───────────────────────────────────────────────────

  /// Stores a payment that the user typed in.
  Future<int> insert(TransactionModel t) async =>
      (await database).insert('transactions', t.toMap());

  /// Stores payments from messages, without the ones that are known already.
  /// Returns how many were new.
  Future<int> insertNew(List<TransactionModel> payments) async {
    final db = await database;
    return db.transaction((txn) async {
      var added = 0;
      for (final t in payments) {
        final same = await _findSame(txn, t);
        if (same == null) {
          await txn.insert('transactions', t.toMap());
          added++;
        } else {
          await _learnFrom(txn, same, t);
        }
      }
      return added;
    });
  }

  /// The stored payment that this message is about, if there is one.
  static Future<TransactionModel?> _findSame(
      DatabaseExecutor db, TransactionModel t) async {
    // 1. The reference number is the same in all messages about a payment
    if (t.upiRef != null) {
      final rows = await db
          .query('transactions', where: 'upi_ref = ?', whereArgs: [t.upiRef]);
      if (rows.isNotEmpty) return TransactionModel.fromMap(rows.first);
    }
    const fiveMinutes = Duration(minutes: 5);
    final near = await db.query('transactions',
        where: "source = 'sms' AND date BETWEEN ? AND ?",
        whereArgs: [
          t.date.subtract(fiveMinutes).toIso8601String(),
          t.date.add(fiveMinutes).toIso8601String(),
        ]);
    for (final old in near.map(TransactionModel.fromMap)) {
      // 2. The very same message, even if the user has changed the amount
      if (old.rawSms == t.rawSms) return old;
      // 3. The bank and the payment app both wrote, only one with a reference
      if (old.type == t.type &&
          old.amount == t.amount &&
          (old.upiRef == null) != (t.upiRef == null) &&
          _mayBeSameAccount(old.account, t.account)) {
        return old;
      }
    }
    return null;
  }

  static bool _mayBeSameAccount(String? a, String? b) =>
      a == null || b == null || a.endsWith(b) || b.endsWith(a);

  /// Takes over what a second message knows better about a stored payment.
  static Future<void> _learnFrom(
      DatabaseExecutor db, TransactionModel old, TransactionModel t) async {
    final changes = <String, Object?>{
      if (old.upiRef == null && t.upiRef != null) 'upi_ref': t.upiRef,
      if (old.account == null && t.account != null) 'account': t.account,
      if (old.merchant == 'Unknown' && t.merchant != 'Unknown') ...{
        'merchant': t.merchant,
        if (old.category == 'Other') 'category': t.category,
      },
      // Paid and received under one reference: the money went to the user's
      // other account, or came back. Nothing was spent and nothing earned.
      if (old.type != t.type && old.amount == t.amount)
        'category': CategoryModel.transfer,
    };
    if (changes.isEmpty) return;
    await db
        .update('transactions', changes, where: 'id = ?', whereArgs: [old.id]);
  }

  // ─── QUERIES ──────────────────────────────────────────────────

  static const _shown = 'deleted = 0';
  static const _counted = "$_shown AND category != '${CategoryModel.transfer}'";

  /// True as soon as there is any payment, in whatever month.
  Future<bool> hasPayments() async {
    final db = await database;
    return (await db.query('transactions', where: _shown, limit: 1)).isNotEmpty;
  }

  /// All transactions of one month, the newest first
  Future<List<TransactionModel>> byMonth(int y, int m) =>
      byRange(DateTime(y, m), DateTime(y, m + 1));

  /// Transactions from [from] on, but before [to], the newest first
  Future<List<TransactionModel>> byRange(DateTime from, DateTime to) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: 'date >= ? AND date < ? AND $_shown',
      whereArgs: [from.toIso8601String(), to.toIso8601String()],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Spending by category for one month, the largest first
  Future<Map<String, double>> categoryTotals(int y, int m) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT category, SUM(amount) AS total
      FROM transactions
      WHERE date >= ? AND date < ? AND type = 'debit' AND $_counted
      GROUP BY category ORDER BY total DESC
    ''', _month(y, m));
    return {
      for (final r in rows)
        r['category'] as String: (r['total'] as num).toDouble()
    };
  }

  /// Total money received in one month
  Future<double> income(int y, int m) => _total(y, m, 'credit');

  /// Total money spent in one month
  Future<double> spent(int y, int m) => _total(y, m, 'debit');

  Future<double> _total(int y, int m, String type) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT SUM(amount) AS total FROM transactions
      WHERE date >= ? AND date < ? AND type = ? AND $_counted
    ''', [..._month(y, m), type]);
    return (rows.first['total'] as num?)?.toDouble() ?? 0;
  }

  /// Totals of six months, the month of [now] last. A month without payments
  /// is in the list too, with zeros.
  Future<List<MonthTotals>> trend6Months(DateTime now) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        substr(date, 1, 7) AS month,
        SUM(CASE WHEN type = 'debit'  THEN amount ELSE 0 END) AS spent,
        SUM(CASE WHEN type = 'credit' THEN amount ELSE 0 END) AS income
      FROM transactions
      WHERE date >= ? AND date < ? AND $_counted
      GROUP BY month
    ''', [
      DateTime(now.year, now.month - 5).toIso8601String(),
      DateTime(now.year, now.month + 1).toIso8601String(),
    ]);
    final byMonth = {for (final r in rows) r['month'] as String: r};
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - 5 + i);
      final r = byMonth[month.toIso8601String().substring(0, 7)];
      return MonthTotals(month,
          income: (r?['income'] as num?)?.toDouble() ?? 0,
          spent: (r?['spent'] as num?)?.toDouble() ?? 0);
    });
  }

  static List<Object> _month(int y, int m) =>
      [DateTime(y, m).toIso8601String(), DateTime(y, m + 1).toIso8601String()];

  // ─── DELETE / UPDATE ──────────────────────────────────────────

  /// A payment from a message is only marked as deleted. Otherwise the next
  /// import would find the message again and bring the payment back.
  Future<void> delete(int id) async {
    final db = await database;
    final gone = await db.delete('transactions',
        where: "id = ? AND source != 'sms'", whereArgs: [id]);
    if (gone == 0) {
      await db.update('transactions', {'deleted': 1},
          where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<void> update(TransactionModel t) async {
    final db = await database;
    await db
        .update('transactions', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }
}
