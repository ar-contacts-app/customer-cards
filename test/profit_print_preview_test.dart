import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/customer.dart';
import 'package:customer_cards/ui/customers_page.dart';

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
  testWidgets('profit page print button', (t) async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final seed = [
      c(1, 'فاطمة علي حسن', 3, '9017', card: true, goods: true, profit: 150),
      c(2, 'محمد أحمد السيد', 5, '4829', card: true, goods: true, profit: 86),
      c(7, 'سعاد حسين محمود', 4, '7710', goods: true),
      c(3, 'مها إبراهيم سيد', 6, '5612', card: true, goods: true, profit: 0),
      c(4, 'يوسف علي حسن', 2, '9041', profit: -40),
      c(5, 'هدى سمير عبد الله', 4, '3384', goods: true, profit: 125),
      c(6, 'خالد منصور علي', 7, '6102', card: true, profit: 0),
      c(8, 'عبد الرحمن محمد إبراهيم السيد الشناوي', 5, '2468', profit: 75),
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

    await t.tap(find.byKey(const Key('totalButton')));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await precacheImage(const AssetImage('assets/pdf_icon.png'),
          t.element(find.byKey(const Key('printReport'))));
    });
    await t.pumpAndSettle();
    expect(find.text('طباعة التقرير'), findsWidgets);
    Future<void> shoot(String path) async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 3);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await shoot('/tmp/prev_profit_print.png');

    await t.tap(find.byKey(const Key('printReport')));
    await t.pumpAndSettle();
    await shoot('/tmp/prev_profit_print_picker.png');
    expect(find.byKey(const Key('month-11')), findsOneWidget);
  });
}
