import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/main.dart';
import 'package:customer_cards/ui/customer_form_dialog.dart';

void main() {
  testWidgets('app renders and add dialog types text under ar-EG', (t) async {
    await t.pumpWidget(const CustomerCardsApp());
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    showAddCustomerDialog(t.element(find.byType(Scaffold).first));
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byKey(const Key('nameField')), 'اختبار');
    await t.enterText(find.byKey(const Key('familyField')), '4');
    await t.pump();
    expect(t.takeException(), isNull);
  });
}
