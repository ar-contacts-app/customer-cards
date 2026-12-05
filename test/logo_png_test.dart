import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('rasterize logo', (t) async {
    t.view.physicalSize = const Size(2400, 1000);
    t.view.devicePixelRatio = 1.0;
    final key = GlobalKey();
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.rtl,
      child: RepaintBoundary(
        key: key,
        child: Container(
          color: const Color(0xFFFFFFFF),
          padding: const EdgeInsets.all(8),
          child: SvgPicture.asset('assets/logo_navy.svg', width: 1500),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final im = await b.toImage(pixelRatio: 1.0);
      final bd = await im.toByteData(format: ui.ImageByteFormat.png);
      File('assets/logo_navy.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
  });
}
