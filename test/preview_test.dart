import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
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
      c(1, 'فاطمة علي حسن', 3, '9017', card: true, profit: 150),
      c(2, 'محمد أحمد السيد', 5, '4829', card: true, goods: true),
      c(7, 'سعاد حسين محمود', 4, '7710', goods: true),
      c(3, 'مها إبراهيم سيد', 6, '5612', card: true, goods: true),
      c(4, 'يوسف علي حسن', 2, '9041', profit: -40),
      c(5, 'هدى سمير عبد الله', 4, '3384'),
      c(6, 'خالد منصور علي', 7, '6102'),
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
    final hAdd = t.getSize(find.byKey(const Key('addButton')));
    final hTot = t.getSize(find.byKey(const Key('totalButton')));
    // ignore: avoid_print
    print('SIZES add=$hAdd total=$hTot');
    expect(hAdd.height, hTot.height);
    expect(hTot.width, hTot.height);
    expect(t.getCenter(find.byKey(const Key('addButton'))).dy,
        t.getCenter(find.byKey(const Key('totalButton'))).dy);
    final cardBox = t.getRect(find.byKey(const ValueKey('row-1')));
    final circ = t.getRect(find.byKey(const Key('card-1')));
    final gcirc = t.getRect(find.byKey(const Key('goods-1')));
    // ignore: avoid_print
    print('EDGES row=$cardBox card=$circ goods=$gcirc');
    final lblR = t.getRect(find.descendant(of: find.byKey(const Key('card-1')), matching: find.byType(Text)));
    final lblL = t.getRect(find.descendant(of: find.byKey(const Key('goods-1')), matching: find.byType(Text)));
    // ignore: avoid_print
    print('LABELS right=$lblR left=$lblL');
    {
      Rect r(Finder f) => t.getRect(f.first);
      Finder card(int n) => find.descendant(
          of: find.byKey(ValueKey('row-$n')), matching: find.byType(Container));
      final m = <String, Rect>{
        'add': r(find.byKey(const Key('addButton'))),
        'total': r(find.byKey(const Key('totalButton'))),
        'title': r(find.text('سكر و زيت')),
        'search': r(find.ancestor(of: find.byType(TextField).first, matching: find.byType(Container))),
        'chipAll': r(find.ancestor(of: find.text('الكل').first, matching: find.byType(Container))),
        'counter': r(find.textContaining('يعرض')),
        'card1': r(card(1)),
        'card2': r(card(7)),
        'name1': r(find.descendant(of: find.byKey(const ValueKey('row-1')), matching: find.text('فاطمة علي حسن'))),
        'detail1': r(find.descendant(of: find.byKey(const ValueKey('row-1')), matching: find.text('9017'))),
        'pill1': r(find.byKey(const Key('profit-1'))),
        'cardChk': r(find.descendant(of: find.byKey(const Key('card-1')), matching: find.byType(AnimatedContainer))),
        'goodsChk': r(find.descendant(of: find.byKey(const Key('goods-1')), matching: find.byType(AnimatedContainer))),
        'lblCard': r(find.descendant(of: find.byKey(const Key('card-1')), matching: find.byType(Text))),
        'lblGoods': r(find.descendant(of: find.byKey(const Key('goods-1')), matching: find.byType(Text))),
      };
      File('/tmp/rects.txt').writeAsStringSync(m.entries
          .map((e) => '${e.key} ${e.value.left} ${e.value.top} ${e.value.right} ${e.value.bottom}')
          .join('\n'));
    }
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_main.png'));

    await t.tap(find.byKey(const Key('goods-2')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_untick.png'));
    await t.tap(find.text('رجوع'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('card-1')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_untick_card.png'));
    await t.tap(find.text('رجوع'));
    await t.pumpAndSettle();
    // Completing a customer: second tick opens the profit popup.
    await t.tap(find.byKey(const Key('goods-1')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_auto.png'));
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();
    expect(find.text('الربح'), findsWidgets);
    await t.tap(find.byKey(const Key('goods-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('signButton')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_auto_neg.png'));
    await t.tap(find.byKey(const Key('signButton')));
    await t.tap(find.byKey(const Key('profitSave')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_auto_done.png'));
    await t.tap(find.byKey(const Key('goods-4')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_moved.png'));

    // Profit popup, positive then negative.
    await t.tap(find.byKey(const Key('profit-1')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_profit_pos.png'));
    await t.tap(find.byKey(const Key('signButton')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_profit_neg.png'));
    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();
    // Total page.
    await t.tap(find.byKey(const Key('totalButton')));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_total.png'));
    await t.tap(find.byKey(const Key('profitBack')));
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
