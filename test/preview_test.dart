import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/customer.dart';
import 'package:customer_cards/ui/customers_page.dart';
import 'package:customer_cards/ui/customer_form_dialog.dart';
import 'package:customer_cards/ui/delete_dialog.dart';

Customer c(int id, String name, int fam, String pin,
        {bool card = false, bool goods = false}) =>
    Customer(
      id: id,
      name: name,
      familySize: fam,
      pin: pin,
      cardReceived: card,
      goodsDelivered: goods,
      createdAt: id,
    );

/// Renders the screens at phone size so the layout can be checked by eye.
void main() {
  testWidgets('screens', (t) async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    final seed = [
      c(1, 'أحمد محمد الشافعي', 5, '48291736', card: true, goods: true),
      c(2, 'سارة عبد الرحمن', 3, '72910458', card: true),
      c(3, 'مها إبراهيم سيد', 6, '56120394'),
      c(4, 'يوسف علي حسن', 2, '90412763'),
      c(5, 'هدى سمير عبد الله', 4, '33847561', goods: true),
      c(6, 'خالد منصور علي', 7, '61029485'),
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
    // Show one PIN so the screenshot has both states.
    await t.tap(find.byKey(const Key('eye-3')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/cards_main.png'));

    // Filter menu expanded.
    await t.tap(find.byKey(const Key('filterButton')));
    await t.pumpAndSettle();
    await expectLater(
        find.byKey(key), matchesGoldenFile('/tmp/cards_filter.png'));
    await t.tap(find.byKey(const Key('filterButton')));
    await t.pumpAndSettle();

    final ctx = t.element(find.byType(Scaffold).first);

    // Add form.
    showAddCustomerDialog(ctx);
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/cards_add.png'));
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();

    // Delete confirmation.
    showDeleteDialog(ctx, 'مها إبراهيم سيد');
    await t.pumpAndSettle();
    await expectLater(
        find.byKey(key), matchesGoldenFile('/tmp/cards_delete.png'));
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();
  });
}
