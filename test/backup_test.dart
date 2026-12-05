import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/backup.dart';
import 'package:customer_cards/data/customer.dart';

Customer c(String name, int fam, String pin,
        {bool card = false, bool goods = false, int profit = 0}) =>
    Customer(
      name: name,
      familySize: fam,
      pin: pin,
      cardReceived: card,
      goodsDelivered: goods,
      profit: profit,
      createdAt: 1700000000000,
    );

Uint8List zipWith(Object json) {
  final b = utf8.encode(jsonEncode(json));
  final a = Archive()..addFile(ArchiveFile('customers.json', b.length, b));
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  test('round trip keeps every field', () {
    final src = [
      c('فاطمة علي حسن', 3, '9017', card: true, profit: 150),
      c('محمد أحمد السيد', 5, '4829', card: true, goods: true, profit: -40),
    ];
    final out = decodeBackup(encodeBackup(src));
    expect(out.length, 2);
    for (var i = 0; i < src.length; i++) {
      expect(out[i].name, src[i].name);
      expect(out[i].familySize, src[i].familySize);
      expect(out[i].pin, src[i].pin);
      expect(out[i].cardReceived, src[i].cardReceived);
      expect(out[i].goodsDelivered, src[i].goodsDelivered);
      expect(out[i].profit, src[i].profit);
      expect(out[i].createdAt, src[i].createdAt);
    }
  });

  test('a backup that also carries the PDF still imports', () {
    final src = [c('فاطمة علي حسن', 3, '9017', card: true, profit: 150)];
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4 fake report'));
    final zip = encodeBackup(src, extra: {'report-2026-11.pdf': pdf});
    final names = ZipDecoder().decodeBytes(zip).files.map((f) => f.name).toList();
    expect(names, containsAll(['customers.json', 'report-2026-11.pdf']));
    final out = decodeBackup(zip);
    expect(out.length, 1);
    expect(out.first.name, 'فاطمة علي حسن');
    expect(out.first.profit, 150);
  });

  test('empty backup is valid', () {
    expect(decodeBackup(encodeBackup(const [])), isEmpty);
  });

  test('rejects things that are not our backup', () {
    final bad = <String, Uint8List>{
      'random bytes': Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]),
      'zip of other app': zipWith({
        'app': 'other',
        'version': 1,
        'customers': <Object>[],
      }),
      'newer format': zipWith({
        'app': 'sakar-w-zeit',
        'version': 99,
        'customers': <Object>[],
      }),
      'customers not a list': zipWith({
        'app': 'sakar-w-zeit',
        'version': 1,
        'customers': 'x',
      }),
      'broken customer': zipWith({
        'app': 'sakar-w-zeit',
        'version': 1,
        'customers': [
          {'name': 'x', 'family_size': '3', 'pin': '1111'},
        ],
      }),
      'empty name': zipWith({
        'app': 'sakar-w-zeit',
        'version': 1,
        'customers': [
          {
            'name': '   ',
            'family_size': 2,
            'pin': '1111',
            'card_received': false,
            'goods_delivered': false,
            'profit': 0,
            'created_at': 1,
          },
        ],
      }),
    };
    for (final e in bad.entries) {
      expect(() => decodeBackup(e.value), throwsA(isA<BackupException>()),
          reason: e.key);
    }
  });

  test('zip without our entry is rejected', () {
    final b = utf8.encode('hi');
    final a = Archive()..addFile(ArchiveFile('notes.txt', b.length, b));
    final zip = Uint8List.fromList(ZipEncoder().encode(a));
    expect(() => decodeBackup(zip), throwsA(isA<BackupException>()));
  });

  test('same person has the same key', () {
    final a = c('أحمد حسن', 2, '1111');
    final b = c('أحمد حسن ', 2, '1111');
    expect(customerKey(a), customerKey(b));
    expect(customerKey(a), isNot(customerKey(c('أحمد حسن', 3, '1111'))));
  });
}
