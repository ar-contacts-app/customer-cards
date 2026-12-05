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
  testWidgets('top area', (t) async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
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
        home: CustomersPage(seed: [
          c(1, 'فاطمة علي حسن', 3, '9017', card: true, profit: 150),
          c(2, 'محمد أحمد السيد', 5, '4829', card: true, goods: true),
          c(3, 'مها إبراهيم سيد', 6, '5612', card: true, goods: true),
        ]),
      ),
    ));
    await t.pumpAndSettle();
    for (final k in ['searchField', 'addButton', 'totalButton', 'appTitle']) {
      // ignore: avoid_print
      print('RECT $k ${t.getRect(find.byKey(Key(k)))}');
    }
    // ignore: avoid_print
    print('SCREEN ${t.view.physicalSize / t.view.devicePixelRatio}');
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/top_shot.png'));
  });
}
