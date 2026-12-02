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
      c(1, 'فاطمة علي حسن', 3, '9017', card: true),
      c(2, 'محمد أحمد السيد', 5, '4829', card: true, goods: true),
      c(3, 'مها إبراهيم سيد', 6, '5612', card: true, goods: true),
      c(4, 'يوسف علي حسن', 2, '9041'),
      c(5, 'هدى سمير عبد الله', 4, '3384'),
      c(6, 'خالد منصور علي', 7, '6102'),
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
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_main.png'));

    // Long-press menu on the first card.
    await t.longPress(find.text('فاطمة علي حسن'));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_menu.png'));
    await t.tapAt(const Offset(20, 20));
    await t.pumpAndSettle();

    // PIN search: only the matching customer stays.
    await t.enterText(find.byType(TextField).first, '3');
    await t.pumpAndSettle();
    await expectLater(
        find.byKey(key), matchesGoldenFile('/tmp/prev_search.png'));
    await t.enterText(find.byType(TextField).first, '');
    await t.pumpAndSettle();

    final ctx = t.element(find.byType(Scaffold).first);

    // Add form with a 4-digit PIN typed.
    showAddCustomerDialog(ctx);
    await t.pumpAndSettle();
    await expectLater(
        find.byKey(key), matchesGoldenFile('/tmp/prev_add_empty.png'));
    await t.enterText(find.byKey(const Key('nameField')), 'فاطمة علي حسن');
    await t.enterText(find.byKey(const Key('familyField')), '3');
    await t.enterText(find.byKey(const Key('pinField')), '9017');
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_add.png'));
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();

    // Delete confirmation.
    showDeleteDialog(ctx, 'مها إبراهيم سيد');
    await t.pumpAndSettle();
    await expectLater(
        find.byKey(key), matchesGoldenFile('/tmp/prev_delete.png'));
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();
  });
}
