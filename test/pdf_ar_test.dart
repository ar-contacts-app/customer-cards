import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('arabic variants', () async {
    final font = pw.Font.ttf(ByteData.sublistView(
        File('assets/fonts/ThmanyahSans-Bold.ttf').readAsBytesSync()));
    final lines = [
      'نوفمبر  2026',
      'عدد العملاء  20',
      'هدى  سمير  عبد  الله',
      'تقرير  شهر  نوفمبر  2026',
      'سمير  عبد الله',
      'نوفمبر 2026',
      'نوفمبر\u00A02026',
      'نوفمبر\u200F 2026',
      'هدى سمير عبد الله',
      'غير مستلمة',
      'غير  مستلمة',
      'عدد العملاء 20',
      'عدد العملاء\u00A020',
    ];
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      textDirection: pw.TextDirection.rtl,
      build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            for (final l in lines)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(l, style: pw.TextStyle(font: font, fontSize: 20)),
              ),
          ]),
    ));
    File('/tmp/ar2.pdf').writeAsBytesSync(await doc.save());
  });
}
