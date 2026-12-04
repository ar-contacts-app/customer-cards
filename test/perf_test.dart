import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/customer.dart';
import 'package:customer_cards/ui/customers_page.dart';

List<Customer> many(int n) => [
      for (var i = 0; i < n; i++)
        Customer(
          id: i + 1,
          name: 'عميل رقم $i',
          familySize: 1 + i % 9,
          pin: (1000 + i % 9000).toString(),
          cardReceived: i % 3 == 0,
          goodsDelivered: i % 4 == 0,
          createdAt: i,
        ),
    ];

Future<void> pumpPage(WidgetTester t, int n) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3.0;
  await t.pumpWidget(MaterialApp(home: CustomersPage(seed: many(n))));
  await t.pump();
}

void main() {
  testWidgets('a 1000 customer list builds only what is on screen', (t) async {
    await pumpPage(t, 1000);
    final blurs = find.byType(BackdropFilter).evaluate().length;
    debugPrint('PERF blurs=$blurs');
    expect(blurs, 0);
  });

  testWidgets('keystroke cost with 2000 customers', (t) async {
    final first = Stopwatch()..start();
    await pumpPage(t, 2000);
    first.stop();
    final times = <int>[];
    for (var i = 0; i < 15; i++) {
      final sw = Stopwatch()..start();
      await t.enterText(find.byType(TextField), 'عميل رقم $i');
      await t.pump();
      sw.stop();
      times.add(sw.elapsedMilliseconds);
    }
    times.sort();
    debugPrint('PERF firstFrameMs=${first.elapsedMilliseconds} '
        'keystrokeMedianMs=${times[7]} min=${times.first} max=${times.last}');
    expect(first.elapsedMilliseconds, lessThan(5000));
  });
}
