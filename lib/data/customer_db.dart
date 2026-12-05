import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'customer.dart';

/// Everything lives in one SQLite table on the device. No network at all.
class CustomerDb {
  CustomerDb._();
  static final CustomerDb instance = CustomerDb._();

  Database? _db;

  Future<Database> get _database async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'customer_cards.db'),
        version: 2,
        onUpgrade: (d, o, n) async {
          if (o < 2) {
            await d.execute(
                'ALTER TABLE customers ADD COLUMN profit INTEGER NOT NULL DEFAULT 0');
          }
        },
        onCreate: (d, v) => d.execute(
          'CREATE TABLE customers('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'name TEXT NOT NULL, '
          'family_size INTEGER NOT NULL DEFAULT 1, '
          'pin TEXT NOT NULL DEFAULT \'\', '
          'card_received INTEGER NOT NULL DEFAULT 0, '
          'goods_delivered INTEGER NOT NULL DEFAULT 0, '
          'profit INTEGER NOT NULL DEFAULT 0, '
          'created_at INTEGER NOT NULL)',
        ),
      );

  Future<List<Customer>> all() async => [
        for (final r in await (await _database).query('customers'))
          Customer.fromMap(r),
      ];

  Future<int> insert(Customer c) async =>
      (await _database).insert('customers', c.toMap());

  Future<void> update(Customer c) async => (await _database)
      .update('customers', c.toMap(), where: 'id = ?', whereArgs: [c.id]);

  Future<void> delete(int id) async => (await _database)
      .delete('customers', where: 'id = ?', whereArgs: [id]);

  Future<void> setFlag(int id, String column, bool value) async =>
      (await _database).update('customers', {column: value ? 1 : 0},
          where: 'id = ?', whereArgs: [id]);

  Future<void> setProfit(int id, int value) async => (await _database)
      .update('customers', {'profit': value}, where: 'id = ?', whereArgs: [id]);

  /// Both checks and the profit go in one write, so a completed customer
  /// can never be stored without its profit.
  Future<void> saveComplete(int id, int profit) async => (await _database)
      .update('customers',
          {'card_received': 1, 'goods_delivered': 1, 'profit': profit},
          where: 'id = ?', whereArgs: [id]);

  /// One transaction: either all of [list] is written or nothing changes.
  Future<void> replaceAll(List<Customer> list) async =>
      (await _database).transaction((txn) async {
        await txn.delete('customers');
        final b = txn.batch();
        for (final c in list) {
          b.insert('customers', c.toMap()..remove('id'));
        }
        await b.commit(noResult: true);
      });

  /// Adds [list] in one transaction and leaves existing rows alone.
  Future<void> insertAll(List<Customer> list) async =>
      (await _database).transaction((txn) async {
        final b = txn.batch();
        for (final c in list) {
          b.insert('customers', c.toMap()..remove('id'));
        }
        await b.commit(noResult: true);
      });
}
