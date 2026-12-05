import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/backup.dart';
import 'package:customer_cards/data/customer.dart';
import 'package:customer_cards/ui/customers_page.dart';

Customer c(int id, String name, int fam, String pin,
        {bool card = false,
        bool goods = false,
        int profit = 0,
        DateTime? createdAt}) =>
    Customer(
      id: id,
      name: name,
      familySize: fam,
      pin: pin,
      cardReceived: card,
      goodsDelivered: goods,
      profit: profit,
      createdAt: createdAt?.millisecondsSinceEpoch ?? id,
    );

final _now = DateTime.now();

final _seed = [
  c(1, 'فاطمة علي حسن', 3, '9017', card: true, profit: 150),
  c(2, 'محمد أحمد السيد', 5, '4829', card: true, goods: true),
  c(7, 'سعاد حسين محمود', 4, '7710', goods: true),
  c(3, 'مها إبراهيم سيد', 6, '5612', card: true, goods: true),
  c(4, 'يوسف علي حسن', 2, '9041', profit: -40, createdAt: _now),
  c(5, 'هدى سمير عبد الله', 4, '3384'),
  c(6, 'خالد منصور علي', 7, '6102'),
];

const _ch = MethodChannel('com.ahib.customer_cards/install');

Future<void> _pump(WidgetTester t, GlobalKey key) async {
  await t.pumpWidget(RepaintBoundary(
    key: key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Thmanyah'),
      builder: (ctx, ch) => Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQuery.of(ctx)
              .copyWith(padding: const EdgeInsets.only(top: 26)),
          child: ch!,
        ),
      ),
      home: CustomersPage(seed: _seed),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, GlobalKey key, String path) async {
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final im = await b.toImage(pixelRatio: 3);
    final bd = await im.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bd!.buffer.asUint8List());
  });
  print('shot $path');
}

void main() {
  setUpAll(() async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
  });

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, (call) async {
      switch (call.method) {
        case 'saveFile':
          return true;
        case 'pickFile':
          return encodeBackup([
            c(0, 'سلمى عمر', 3, '2222'),
            c(0, 'أحمد حسن', 2, '1111', card: true, profit: 60),
          ]);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ch, null);
  });

  testWidgets('backup sheet', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final key = GlobalKey();
    await _pump(t, key);
    await t.longPress(find.byKey(const Key('addButton')));
    await t.pumpAndSettle();
    await _shot(t, key, '/tmp/prev_backup_sheet.png');
  });

  testWidgets('import mode dialog', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final key = GlobalKey();
    await _pump(t, key);
    await t.longPress(find.byKey(const Key('addButton')));
    await t.pumpAndSettle();
    print('sheet up');
    await t.tap(find.byKey(const Key('backup-import')));
    await t.pump();
    print('tapped import');
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    print('dialog should be up');
    await _shot(t, key, '/tmp/prev_import_mode.png');
  });

  testWidgets('report sheet from profit chip', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final key = GlobalKey();
    await _pump(t, key);
    await t.tap(find.byKey(const Key('profit-1')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 350));
    await _shot(t, key, '/tmp/prev_report_sheet.png');
  });

  testWidgets('month picker', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final key = GlobalKey();
    await _pump(t, key);
    await t.longPress(find.byKey(const Key('addButton')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('backup-export')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 300));
    await _shot(t, key, '/tmp/prev_month_picker.png');
  });

  testWidgets('export toast', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final key = GlobalKey();
    await _pump(t, key);
    await t.longPress(find.byKey(const Key('addButton')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('backup-export')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, key, '/tmp/prev_export_toast.png');
  });
}
