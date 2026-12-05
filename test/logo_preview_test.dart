import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/customer.dart';
import 'package:customer_cards/ui/customers_page.dart';
import 'package:customer_cards/ui/customer_form_dialog.dart';
import 'package:customer_cards/ui/delete_dialog.dart';

Customer c(int id, String name, int fam, String pin,
        {bool card = false, bool goods = false, int profit = 0}) =>
    Customer(
      id: id,
      name: name,
      familySize: fam,
      pin: pin,
      cardReceived: card,
      goodsDelivered: goods,
      profit: profit,
      createdAt: id,
    );

void main() {
  testWidgets('logo at list end', (t) async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final seed = [
      c(1, 'فاطمة علي حسن', 3, '9017', card: true, profit: 150),
      c(2, 'محمد أحمد السيد', 5, '4829', card: true, goods: true),
      c(7, 'سعاد حسين محمود', 4, '7710', goods: true),
      c(3, 'مها إبراهيم سيد', 6, '5612', card: true, goods: true),
      c(4, 'يوسف علي حسن', 2, '9041', profit: -40),
      c(5, 'هدى سمير عبد الله', 4, '3384'),
      c(6, 'خالد منصور علي', 7, '6102'),
      c(8, 'عبد الرحمن محمد إبراهيم السيد', 5, '2468', profit: 75),
      c(9, 'أحمد حسن', 2, '1111'),
      c(10, 'سلمى عمر', 3, '2222'),
    ];
    final key = GlobalKey();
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
        home: CustomersPage(seed: seed),
      ),
    ));
    await t.pumpAndSettle();
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_logo.png'));
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final im = await b.toImage(pixelRatio: 3);
      final bd = await im.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/prev_logo_3x.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
  });
}
