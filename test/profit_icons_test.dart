import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/ui/style.dart';

String ic(String body, {String stroke = '#1B365D', String fill = 'none'}) =>
    '<svg viewBox="0 0 24 24" fill="$fill" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">$body</svg>';

void main() {
  testWidgets('profit icon options', (t) async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;

    const banknote =
        '<rect x="2.5" y="6" width="19" height="12" rx="3"/><circle cx="12" cy="12" r="2.6"/><path d="M6 9.5v.01M18 14.5v.01"/>';
    const coinStack =
        '<ellipse cx="12" cy="6.5" rx="7" ry="3"/><path d="M5 6.5v5c0 1.7 3.1 3 7 3s7-1.3 7-3v-5"/><path d="M5 11.5v5c0 1.7 3.1 3 7 3s7-1.3 7-3v-5"/>';
    const wallet =
        '<path d="M4 7.5A2.5 2.5 0 0 1 6.5 5H18v3"/><rect x="3" y="7.5" width="18" height="12" rx="3"/><path d="M16.5 13.5h.01"/>';
    const trend =
        '<path d="M3.5 17l5.5-5.5 4 4L20.5 8"/><path d="M15 8h5.5v5.5"/>';
    const coinG =
        '<circle cx="12" cy="12" r="9"/><path d="M15.5 9.2c-.6-1-1.7-1.6-3.1-1.6-2 0-3.4 1.5-3.4 3.4v1M9 13h6M8.5 16.4h7"/>';
    const handCoin =
        '<circle cx="12" cy="9" r="5.5"/><path d="M12 6.8v4.4M10.4 8.3h2.6a.9.9 0 0 1 0 1.8h-1.6a.9.9 0 0 0 0 1.8H14"/><path d="M5 20h14"/>';

    Widget pill(String body, {String? label, Color? bgc, String stroke = '#1B365D', Color tc = muted, String fill = 'none', bool circle = false}) =>
        Container(
          width: circle ? 24 : null,
          height: circle ? 24 : null,
          margin: const EdgeInsetsDirectional.only(start: 6),
          padding: circle ? null : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          alignment: circle ? Alignment.center : null,
          decoration: BoxDecoration(
            color: bgc ?? Colors.white,
            shape: circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: circle ? null : BorderRadius.circular(10),
            border: Border.all(color: line),
          ),
          child: circle
              ? svg(ic(body, stroke: stroke, fill: fill), 14)
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  svg(ic(body, stroke: stroke, fill: fill), 13),
                  const SizedBox(width: 3),
                  Text(label ?? 'الربح', style: TextStyle(fontSize: 10, color: tc, height: 1.2)),
                ]),
        );
    Widget top(String body, {String stroke = '#1B365D', Color? bgc, String fill = 'none'}) => Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: bgc ?? Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: line)),
          child: svg(ic(body, stroke: stroke, fill: fill), 18),
        );

    Widget row(int n, Widget empty, Widget filled, Widget topBtn) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Row(children: [
            Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: navy, shape: BoxShape.circle),
                child: Text('$n',
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: line)),
                child: Column(children: [
                  Row(children: [
                    const Expanded(child: Text('فاطمة علي حسن', style: TextStyle(fontSize: 14, color: ink))),
                    empty,
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Expanded(child: Text('يوسف علي حسن', style: TextStyle(fontSize: 14, color: ink))),
                    filled,
                    const SizedBox(width: 10),
                    topBtn,
                  ]),
                ]),
              ),
            ),
          ]),
        );

    Widget amt(String body, {String stroke = '#1F9D5A', bool circle = false, String fill = 'none'}) =>
        pill(body, label: '+150', tc: profitG, stroke: stroke, circle: false, fill: fill);

    final rows = <Widget>[
      // 1 banknote outline pill (current)
      row(1, pill(banknote), amt(banknote), top(banknote)),
      // 2 coin stack
      row(2, pill(coinStack), amt(coinStack), top(coinStack)),
      // 3 wallet
      row(3, pill(wallet), amt(wallet), top(wallet)),
      // 4 trend arrow
      row(4, pill(trend), amt(trend), top(trend)),
      // 5 coin with pound sign look, solid navy chip
      row(5, pill(coinG, bgc: const Color(0xFFEAF0F8)), amt(coinG), top(coinG, bgc: const Color(0xFFEAF0F8))),
      // 6 icon only round, no label, navy filled
      row(6, pill(handCoin, circle: true, bgc: navy, stroke: '#FFFFFF'),
          pill(handCoin, circle: true, bgc: navy, stroke: '#FFFFFF'),
          top(handCoin, bgc: navy, stroke: '#FFFFFF')),
    ];

    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Thmanyah'),
        builder: (ctx, ch) => Directionality(textDirection: TextDirection.rtl, child: ch!),
        home: Scaffold(
          backgroundColor: bg,
          body: SafeArea(
            child: Column(children: [
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text('اختار شكل أيقونة الربح', style: TextStyle(fontSize: 17, color: ink)),
              ),
              ...rows,
            ]),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_profit_icons.png'));
  });
}

const profitG = Color(0xFF1F9D5A);
