import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/ui/style.dart';

String ic(String body, {String stroke = '#D9453C'}) =>
    '<svg viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">$body</svg>';

void main() {
  testWidgets('delete icon options', (t) async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    const pale = Color(0xFFFBE9E7);
    Widget badge(Widget icon, {Color bgc = pale, Border? border}) => Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bgc, shape: BoxShape.circle, border: border),
        child: icon);
    const sleek =
        '<path d="M4 7h16"/><path d="M9 7V5.5A1.5 1.5 0 0 1 10.5 4h3A1.5 1.5 0 0 1 15 5.5V7"/><path d="M6.5 7l.8 11.2A2 2 0 0 0 9.3 20h5.4a2 2 0 0 0 2-1.8L17.5 7"/><path d="M10 11v5M14 11v5"/>';
    const lidded =
        '<rect x="3.5" y="5.5" width="17" height="3" rx="1.5"/><path d="M9.5 5.5V4a.8.8 0 0 1 .8-.8h3.4a.8.8 0 0 1 .8.8v1.5"/><path d="M5.7 8.5l.9 10.3A2 2 0 0 0 8.6 20.6h6.8a2 2 0 0 0 2-1.8l.9-10.3"/><path d="M10 12v5M14 12v5"/>';
    const solid =
        '<path d="M4 6.5h16"/><path d="M9.5 6.5V4.8h5v1.7"/><path d="M5.8 9h12.4l-.8 9.9a2 2 0 0 1-2 1.8H8.6a2 2 0 0 1-2-1.8z" fill="#D9453C"/><path d="M10 12v5M14 12v5" stroke="#FFFFFF"/>';
    final opts = <Widget>[
      // 1: sleek modern outline
      badge(svg(ic(sleek), 20)),
      // 2: with lid detail
      badge(svg(ic(lidded), 20)),
      // 3: rounded solid body
      badge(svg(ic(solid), 20)),
      // 4: solid badge, white trash
      badge(svg(ic(sleek, stroke: '#FFFFFF'), 20), bgc: const Color(0xFFD9453C)),
    ];
    Widget card(int n, Widget icon) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(children: [
            Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration:
                    const BoxDecoration(color: navy, shape: BoxShape.circle),
                child: Text('$n',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700))),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: line)),
                child: Column(children: [
                  Row(children: [
                    const Expanded(
                        child: Text('تعديل العميل',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: ink))),
                    icon,
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    height: 44,
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                        color: const Color(0xFFFCFBF9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: line)),
                    child: const Text('فاطمة علي حسن',
                        style: TextStyle(fontSize: 15, color: ink)),
                  ),
                ]),
              ),
            ),
          ]),
        );
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: DefaultTextStyle(
          style: const TextStyle(fontFamily: 'Thmanyah', color: ink),
          child: Container(
            color: bg,
            padding: const EdgeInsets.only(top: 40),
            child: Column(children: [
              for (var i = 0; i < opts.length; i++) card(i + 1, opts[i]),
              const SizedBox(height: 16),
              const Text('تكبير', style: TextStyle(fontSize: 13, color: muted)),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (var i = 0; i < opts.length; i++)
                  Column(children: [
                    SizedBox(
                        width: 64,
                        height: 64,
                        child: FittedBox(child: i == 0 ? opts[0] : i == 1 ? opts[1] : i == 2 ? opts[2] : opts[3])),
                    const SizedBox(height: 6),
                    Text('${i + 1}', style: const TextStyle(fontSize: 14, color: navy, fontWeight: FontWeight.w700)),
                  ])
              ]),
            ]),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('/tmp/prev_delete_icons.png'));
  });
}
