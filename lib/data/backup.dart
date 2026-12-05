import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

import 'customer.dart';

const _appId = 'sakar-w-zeit';
const _formatVersion = 1;
const _entryName = 'customers.json';

/// A readable problem with a backup file (message is shown to the user).
class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

/// All customers as a ZIP holding one JSON file, plus any extra files such
/// as the PDF report. Import reads only [customers.json] and ignores the rest.
Uint8List encodeBackup(List<Customer> customers,
    {DateTime? now, Map<String, Uint8List> extra = const {}}) {
  final json = jsonEncode({
    'app': _appId,
    'version': _formatVersion,
    'exported_at': (now ?? DateTime.now()).toIso8601String(),
    'count': customers.length,
    'customers': [
      for (final c in customers)
        {
          'name': c.name,
          'family_size': c.familySize,
          'pin': c.pin,
          'card_received': c.cardReceived,
          'goods_delivered': c.goodsDelivered,
          'profit': c.profit,
          'created_at': c.createdAt,
        },
    ],
  });
  final bytes = utf8.encode(json);
  final archive = Archive()..addFile(ArchiveFile(_entryName, bytes.length, bytes));
  for (final e in extra.entries) {
    archive.addFile(ArchiveFile(e.key, e.value.length, e.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Reads and checks a backup. Throws [BackupException] for anything that is
/// not a complete, valid backup, so nothing half-valid is ever imported.
List<Customer> decodeBackup(Uint8List data) {
  if (data.length > 50 * 1024 * 1024) {
    throw const BackupException('الملف كبير أوي ومش ملف نسخة صحيح');
  }
  Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(data);
  } catch (_) {
    throw const BackupException('الملف ده مش ZIP صحيح');
  }
  final file = archive.files
      .where((f) => f.isFile && f.name == _entryName)
      .firstOrNull;
  if (file == null) {
    throw const BackupException('الملف مش نسخة من سكر و زيت');
  }
  if (file.size > 30 * 1024 * 1024) {
    throw const BackupException('الملف كبير أوي ومش ملف نسخة صحيح');
  }
  Object? root;
  try {
    root = jsonDecode(utf8.decode(file.content as List<int>));
  } catch (_) {
    throw const BackupException('بيانات الملف تالفة');
  }
  if (root is! Map || root['app'] != _appId) {
    throw const BackupException('الملف مش نسخة من سكر و زيت');
  }
  final v = root['version'];
  if (v is! int || v < 1 || v > _formatVersion) {
    throw const BackupException('الملف من إصدار أحدث. حدّث التطبيق الأول');
  }
  final list = root['customers'];
  if (list is! List || list.length > 200000) {
    throw const BackupException('بيانات الملف تالفة');
  }
  final out = <Customer>[];
  for (final e in list) {
    out.add(_customer(e));
  }
  return out;
}

Customer _customer(Object? e) {
  const bad = BackupException('في بيانات عميل تالفة في الملف، ما اتستوردش حاجة');
  if (e is! Map) throw bad;
  final name = e['name'];
  final fam = e['family_size'];
  final pin = e['pin'];
  final card = e['card_received'];
  final goods = e['goods_delivered'];
  final profit = e['profit'];
  final created = e['created_at'];
  if (name is! String || name.trim().isEmpty || name.length > 200) throw bad;
  if (fam is! int || fam < 0 || fam > 1000) throw bad;
  if (pin is! String || pin.length > 20) throw bad;
  if (card is! bool || goods is! bool) throw bad;
  if (profit is! int || profit.abs() > 1000000000) throw bad;
  if (created is! int) throw bad;
  return Customer(
    name: name.trim(),
    familySize: fam,
    pin: pin,
    cardReceived: card,
    goodsDelivered: goods,
    profit: profit,
    createdAt: created,
  );
}

/// Same person in the file and on the phone.
String customerKey(Customer c) =>
    '${c.name.trim().toLowerCase()}|${c.pin}|${c.familySize}';

const _channel = MethodChannel('com.ahib.customer_cards/install');

/// Android's own "save as" screen. Returns true when the file was written.
/// [mime] tells Android what kind of file this is, so a PDF is saved as a PDF
/// and not as a ZIP.
Future<bool> saveBackupFile(String name, Uint8List bytes,
    {String mime = 'application/octet-stream'}) async {
  try {
    return (await _channel.invokeMethod<bool>(
            'saveFile', {'name': name, 'bytes': bytes, 'mime': mime})) ??
        false;
  } catch (_) {
    throw const BackupException('تعذر حفظ الملف');
  }
}

/// Android's own file picker. Returns null when the user backs out.
Future<Uint8List?> pickBackupFile() async {
  try {
    return await _channel.invokeMethod<Uint8List>('pickFile');
  } catch (_) {
    throw const BackupException('تعذر فتح الملف');
  }
}
