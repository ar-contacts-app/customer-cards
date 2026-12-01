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
        version: 1,
        onCreate: (d, v) => d.execute(
          'CREATE TABLE customers('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'name TEXT NOT NULL, '
          'family_size INTEGER NOT NULL DEFAULT 1, '
          'pin TEXT NOT NULL DEFAULT \'\', '
          'card_received INTEGER NOT NULL DEFAULT 0, '
          'goods_delivered INTEGER NOT NULL DEFAULT 0, '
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
}
