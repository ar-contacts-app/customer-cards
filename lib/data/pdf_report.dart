import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'customer.dart';

const _navy = Color(0xFF1B365D);
const _ink = Color(0xFF1F1B16);
const _muted = Color(0xFF8A8378);
const _lineColor = Color(0xFFE5E0D8);
const _zebra = Color(0xFFF7F4EF);
const _green = Color(0xFF1F9D5A);
const _red = Color(0xFFD9453C);

const arabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String monthTitle(int year, int month) =>
    'تقرير شهر ${arabicMonths[month - 1]} $year';

/// A4 in points, and the scale pages are painted at (about 180 dpi).
const double _pw = 595.28;
const double _ph = 841.89;

/// The report is painted with Flutter's own text engine, so Arabic shaping is
/// exactly the app's. Each page is a bitmap, then wrapped in a PDF page: the
/// PDF looks identical everywhere, offline, with no font embedding needed.
Future<Uint8List> buildReportPdf({
  required List<Customer> customers,
  required int year,
  required int month,
  required Uint8List logoPng,
  double pixelRatio = 2.0,
  bool showNewBadge = true,
  String? title,
}) async {
  final reportTitle = title ?? monthTitle(year, month);
  final pages = await renderReportPages(
    customers: customers,
    year: year,
    month: month,
    logoPng: logoPng,
    pixelRatio: pixelRatio,
    showNewBadge: showNewBadge,
    title: reportTitle,
  );
  final doc = pw.Document(title: reportTitle);
  for (final png in pages) {
    final img = pw.MemoryImage(png);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (ctx) => pw.FullPage(
        ignoreMargins: true,
        child: pw.Image(img, fit: pw.BoxFit.fill),
      ),
    ));
  }
  return doc.save();
}

/// One PNG per page, at [pixelRatio] times A4 points.
Future<List<Uint8List>> renderReportPages({
  required List<Customer> customers,
  required int year,
  required int month,
  required Uint8List logoPng,
  double pixelRatio = 2.0,
  bool showNewBadge = true,
  String? title,
}) async {
  final reportTitle = title ?? monthTitle(year, month);
  final logoCodec = await ui.instantiateImageCodec(logoPng);
  final logo = (await logoCodec.getNextFrame()).image;

  final complete = customers.where((c) => c.complete).length;
  final profit = customers.fold<int>(0, (s, c) => s + c.profit);

  const bandH = 62.0;
  const statH = 52.0;
  const headH = 26.0;
  const rowH = 23.0;
  // Bottom of every page: the signature, then the page numbers under it.
  const bottomZone = 96.0;
  const margin = 32.0;
  final contentW = _pw - margin * 2;
  final firstTableTop = bandH + 16 + statH + 18;
  final otherTableTop = bandH + 16;

  // Pagination: the first page carries the summary boxes.
  final pages = <List<Customer>>[];
  var i = 0;
  while (i < customers.length) {
    final top = pages.isEmpty ? firstTableTop : otherTableTop;
    final room = _ph - bottomZone - top - headH;
    final take = (room / rowH).floor().clamp(1, customers.length - i);
    pages.add(customers.sublist(i, i + take));
    i += take;
  }
  if (pages.isEmpty) pages.add(const []);

  final out = <Uint8List>[];
  for (var p = 0; p < pages.length; p++) {
    final tableTop = p == 0 ? firstTableTop : otherTableTop;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.scale(pixelRatio);
    c.drawRect(const Rect.fromLTWH(0, 0, _pw, _ph),
        Paint()..color = const Color(0xFFFFFFFF));

    // Blue band with the month.
    c.drawRect(const Rect.fromLTWH(0, 0, _pw, bandH),
        Paint()..color = _navy);
    // Header: the app name on top, the report title under it, on every page.
    final titleTp = _measure(reportTitle, 18);
    final brandTp = _measure('سكر و زيت', 12);
    final titleX = _pw - margin - titleTp.width;
    _text(c, 'سكر و زيت',
        size: 12,
        color: const Color(0xCCFFFFFF),
        box: Rect.fromLTWH(titleX - 20, 9, brandTp.width + 24, 17),
        align: TextAlign.right);
    _text(c, reportTitle,
        size: 18,
        color: const Color(0xFFFFFFFF),
        box: Rect.fromLTWH(titleX - 20, 27, titleTp.width + 24, 26),
        align: TextAlign.right);

    if (p == 0) {
      // Summary boxes.
      final w = (contentW - 16) / 3;
      final stats = [
        ('${customers.length}', 'عدد العملاء'),
        ('$complete', 'مكتمل'),
        ('$profit', 'إجمالي الربح'),
      ];
      for (var k = 0; k < 3; k++) {
        final x = margin + (w + 8) * k;
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, bandH + 16, w, statH),
          const Radius.circular(8),
        );
        c.drawRRect(r, Paint()..color = _zebra);
        c.drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .6
              ..color = _lineColor);
        _text(c, stats[k].$1,
            size: 16,
            color: k == 2
                ? (profit > 0 ? _green : (profit < 0 ? _red : _navy))
                : _navy,
            box: Rect.fromLTWH(x, bandH + 16, w, 30),
            align: TextAlign.center,
            vCenter: true,
            ltr: true);
        _text(c, stats[k].$2,
            size: 9.5,
            color: _muted,
            box: Rect.fromLTWH(x, bandH + 44, w, 18),
            align: TextAlign.center,
            vCenter: true);
      }
    }

    // Table header.
    c.drawRect(Rect.fromLTWH(margin, tableTop, contentW, headH),
        Paint()..color = _navy);
    final nameW = contentW * .46;
    final colW = (contentW - nameW) / 5;
    final cols = <(String, double, double)>[
      ('الاسم', margin + contentW - nameW, nameW),
      ('الأفراد', margin + colW * 4, colW),
      ('الرقم السري', margin + colW * 3, colW),
      ('البطاقة', margin + colW * 2, colW),
      ('البضاعة', margin + colW * 1, colW),
      ('الربح', margin, colW),
    ];
    for (var k = 0; k < cols.length; k++) {
      _text(c, cols[k].$1,
          size: 9.5,
          color: const Color(0xFFFFFFFF),
          box: Rect.fromLTWH(cols[k].$2, tableTop, cols[k].$3, headH),
          align: k == 0 ? TextAlign.right : TextAlign.center,
          vCenter: true);
    }

    // Rows.
    final rows = pages[p];
    for (var r = 0; r < rows.length; r++) {
      final y = tableTop + headH + r * rowH;
      if (r.isEven) {
        c.drawRect(Rect.fromLTWH(margin, y, contentW, rowH),
            Paint()..color = _zebra);
      }
      c.drawLine(Offset(margin, y + rowH), Offset(margin + contentW, y + rowH),
          Paint()
            ..color = _lineColor
            ..strokeWidth = .5);
      final cu = rows[r];
      final values = [
        cu.name,
        '${cu.familySize}',
        cu.pin.isEmpty ? '—' : cu.pin,
        cu.cardReceived ? 'تم' : '—',
        cu.goodsDelivered ? 'تم' : '—',
        cu.profit == 0 ? '0' : (cu.profit > 0 ? '${cu.profit}' : '-${-cu.profit}'),
      ];
      final isNew = showNewBadge && _isNew(cu, year, month);
      for (var k = 0; k < values.length; k++) {
        if (k == 0 && isNew) {
          _text(c, values[k],
              size: 10,
              color: _ink,
              box: Rect.fromLTWH(
                  cols[0].$2 + 44, y, cols[0].$3 - 44, rowH),
              align: TextAlign.right,
              vCenter: true,
              shrinkTo: 7.5);
          _pill(c, 'جديد',
              Rect.fromLTWH(cols[0].$2 + 6, y + (rowH - 13) / 2, 34, 13));
          continue;
        }
        _text(c, values[k],
            size: 10,
            color: k == 5
                ? (cu.profit > 0 ? _green : (cu.profit < 0 ? _red : _ink))
                : _ink,
            box: Rect.fromLTWH(cols[k].$2, y, cols[k].$3, rowH),
            align: k == 0 ? TextAlign.right : TextAlign.center,
            vCenter: true,
            ltr: k > 0,
            shrinkTo: k == 0 ? 7.5 : null);
      }
    }

    // Table outline.
    final tableH = headH + rows.length * rowH;
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(margin, tableTop, contentW, tableH),
            const Radius.circular(6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6
          ..color = _lineColor);

    // Signature: the logo alone, small, at the foot of every page.
    final lw = 96.0;
    final lh = lw * logo.height / logo.width;
    c.drawImageRect(
      logo,
      Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
      Rect.fromLTWH((_pw - lw) / 2, _ph - 74, lw, lh),
      Paint()..filterQuality = FilterQuality.high,
    );

    // Page number: bottom-left of the page, clear of the logo signature.
    final fy = _ph - 34;
    _text(c, 'صفحة ${p + 1} من ${pages.length}',
        size: 8.5,
        color: _muted,
        box: Rect.fromLTWH(margin, fy, contentW * .5, 16),
        align: TextAlign.left);

    final pic = rec.endRecording();
    final img = await pic.toImage(
        (_pw * pixelRatio).round(), (_ph * pixelRatio).round());
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    out.add(bd!.buffer.asUint8List());
    img.dispose();
    pic.dispose();
  }
  logo.dispose();
  return out;
}

/// Width of one line of text at [size].
TextPainter _measure(String text, double size) => TextPainter(
      text: TextSpan(
        text: text,
        style:
            TextStyle(fontFamily: 'Thmanyah', fontSize: size, height: 1.25),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();

/// True when the customer was added during the report's month.
bool _isNew(Customer c, int year, int month) {
  if (c.createdAt <= 0) return false;
  final d = DateTime.fromMillisecondsSinceEpoch(c.createdAt);
  return d.year == year && d.month == month;
}

/// Small rounded badge with a short word inside.
void _pill(Canvas c, String text, Rect box) {
  final r = RRect.fromRectAndRadius(box, const Radius.circular(6));
  c.drawRRect(r, Paint()..color = const Color(0x141B365D));
  c.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6
        ..color = const Color(0x551B365D));
  _text(c, text,
      size: 8, color: _navy, box: box, align: TextAlign.center, vCenter: true);
}

/// Paints one line of text inside [box].
void _text(
  Canvas c,
  String text, {
  required double size,
  required Color color,
  required Rect box,
  TextAlign align = TextAlign.right,
  bool vCenter = false,
  bool ltr = false,
  double? shrinkTo,
}) {
  var fs = size;
  TextPainter tp;
  while (true) {
    tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Thmanyah',
        fontSize: size,
        color: color,
        height: 1.25,
      ),
    ),
    textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
      textAlign: align,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: box.width - 12);
    if (shrinkTo == null || tp.width < box.width - 12 || fs <= shrinkTo) break;
    fs = (fs - .25).clamp(shrinkTo, size);
    tp.dispose();
  }
  final dy = vCenter ? box.top + (box.height - tp.height) / 2 : box.top;
  final dx = align == TextAlign.center
      ? box.left + (box.width - tp.width) / 2
      : (align == TextAlign.right ? box.right - tp.width - 6 : box.left + 6);
  tp.paint(c, Offset(dx, dy));
}
