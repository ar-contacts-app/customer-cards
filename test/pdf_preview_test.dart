import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:customer_cards/data/customer.dart';
import 'package:customer_cards/data/backup.dart';
import 'package:customer_cards/data/pdf_report.dart';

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
      // Every seventh customer (and the first three) joined in the report's
      // month; the rest joined earlier.
      createdAt: (id < 4 || id % 7 == 1)
          ? DateTime(2026, 11, 2 + id % 25).millisecondsSinceEpoch
          : DateTime(2026, 8 + id % 3, 1 + id % 27).millisecondsSinceEpoch,
    );

void main() {
  setUpAll(() async {
    final fl = FontLoader('Thmanyah')
      ..addFont(Future.value(ByteData.view(
          File('assets/fonts/ThmanyahSans.otf').readAsBytesSync().buffer)));
    await fl.load();
  });

  test('report pdf', () async {
    final list = [
      c(1, 'فاطمة علي حسن', 2, '1037', card: true, goods: true, profit: 73),
      c(2, 'محمد أحمد السيد', 3, '1074', card: true, goods: true, profit: 86),
      c(3, 'سعاد حسين محمود', 4, '1111', card: false, goods: true, profit: 0),
      c(4, 'مها إبراهيم سيد', 5, '1148', card: true, goods: false, profit: 0),
      c(5, 'يوسف علي حسن', 6, '1185', card: true, goods: true, profit: 125),
      c(6, 'هدى سمير عبد الله', 7, '1222', card: false, goods: true, profit: 0),
      c(7, 'خالد منصور علي', 1, '1259', card: true, goods: true, profit: 151),
      c(8, 'عبد الرحمن محمد إبراهيم السيد', 2, '1296', card: true, goods: false, profit: 0),
      c(9, 'أحمد حسن', 3, '1333', card: false, goods: true, profit: 0),
      c(10, 'سلمى عمر', 4, '1370', card: true, goods: true, profit: 190),
      c(11, 'نادية فتحي عبد الرحيم', 5, '1407', card: true, goods: true, profit: 203),
      c(12, 'مصطفى كامل السيد', 6, '1444', card: false, goods: false, profit: 0),
      c(13, 'إيمان صابر محمود', 7, '1481', card: true, goods: true, profit: 229),
      c(14, 'طه عبد العزيز', 1, '1518', card: true, goods: true, profit: 242),
      c(15, 'سمية رشدي', 2, '1555', card: false, goods: true, profit: 0),
      c(16, 'حسن علي مبروك', 3, '1592', card: true, goods: false, profit: 0),
      c(17, 'أمينة سعد', 4, '1629', card: true, goods: true, profit: 281),
      c(18, 'كريم فؤاد', 5, '1666', card: false, goods: true, profit: 0),
      c(19, 'ليلى منير', 6, '1703', card: true, goods: true, profit: 307),
      c(20, 'رامي جابر', 7, '1740', card: true, goods: false, profit: 0),
      c(21, 'سيد إبراهيم', 1, '1777', card: false, goods: true, profit: -40),
      c(22, 'منى صلاح', 2, '1814', card: true, goods: true, profit: 96),
      c(23, 'عمرو زكي', 3, '1851', card: true, goods: true, profit: 109),
      c(24, 'بسمة عادل', 4, '1888', card: false, goods: false, profit: 0),
      c(25, 'شريف حمدي', 5, '1925', card: true, goods: true, profit: 135),
      c(26, 'نرمين فوزي', 6, '1962', card: true, goods: true, profit: 148),
      c(27, 'وليد سمير', 7, '1999', card: false, goods: true, profit: 0),
      c(28, 'هالة مصطفى', 1, '2036', card: true, goods: false, profit: -40),
      c(29, 'إسلام رفعت', 2, '2073', card: true, goods: true, profit: 187),
      c(30, 'دنيا شعبان', 3, '2110', card: false, goods: true, profit: 0),
      c(31, 'أيمن قاسم', 4, '2147', card: true, goods: true, profit: 213),
      c(32, 'رضوى نبيل', 5, '2184', card: true, goods: false, profit: 0),
      c(33, 'تامر عزت', 6, '2221', card: false, goods: true, profit: 0),
      c(34, 'صفاء مجدي', 7, '2258', card: true, goods: true, profit: 252),
      c(35, 'محمود العربي', 1, '2295', card: true, goods: true, profit: 265),
      c(36, 'غادة سليم', 2, '2332', card: false, goods: false, profit: 0),
      c(37, 'أنس شوقي', 3, '2369', card: true, goods: true, profit: 291),
      c(38, 'ياسمين راضي', 4, '2406', card: true, goods: true, profit: 304),
      c(39, 'بدر عبد الغني', 5, '2443', card: false, goods: true, profit: 0),
      c(40, 'سارة فهمي', 6, '2480', card: true, goods: false, profit: 0),
      c(41, 'زياد مرسي', 7, '2517', card: true, goods: true, profit: 93),
      c(42, 'هند جمال', 1, '2554', card: false, goods: true, profit: -40),
      c(43, 'عصام داوود', 2, '2591', card: true, goods: true, profit: 119),
      c(44, 'نورهان علي', 3, '2628', card: true, goods: false, profit: 0),
      c(45, 'شادي يوسف', 4, '2665', card: false, goods: true, profit: 0),
      c(46, 'سامح عاطف', 1, '1000', card: false, goods: false, profit: 0),
      c(47, 'ريهام سالم', 4, '1053', card: true, goods: true, profit: 77),
      c(48, 'جمال الشريف', 7, '1106', card: true, goods: true, profit: 94),
      c(49, 'هشام الديب', 3, '1159', card: false, goods: true, profit: 0),
      c(50, 'عبير نصر', 6, '1212', card: true, goods: false, profit: 0),
      c(51, 'أشرف توفيق', 2, '1265', card: true, goods: true, profit: 145),
      c(52, 'لبنى عثمان', 5, '1318', card: false, goods: true, profit: 0),
      c(53, 'مجدي صبحي', 1, '1371', card: true, goods: true, profit: 179),
      c(54, 'سناء راشد', 4, '1424', card: true, goods: false, profit: 0),
      c(55, 'فتحي الشاذلي', 7, '1477', card: false, goods: true, profit: 0),
      c(56, 'إنجي ممدوح', 3, '1530', card: true, goods: true, profit: 230),
      c(57, 'بلال عبد الحميد', 6, '1583', card: true, goods: true, profit: 247),
      c(58, 'سماح العشري', 2, '1636', card: false, goods: false, profit: 0),
      c(59, 'ياسر بدوي', 5, '1689', card: true, goods: true, profit: 81),
      c(60, 'نسرين الحلواني', 1, '1742', card: true, goods: true, profit: 98),
      c(61, 'حاتم عيد', 4, '1795', card: false, goods: true, profit: 0),
      c(62, 'أمل شاكر', 7, '1848', card: true, goods: false, profit: 0),
      c(63, 'رأفت زهران', 3, '1901', card: true, goods: true, profit: 149),
      c(64, 'شيماء قنديل', 6, '1954', card: false, goods: true, profit: 0),
      c(65, 'عادل بكر', 2, '2007', card: true, goods: true, profit: 183),
      c(66, 'منال سيف', 5, '2060', card: true, goods: false, profit: 0),
      c(67, 'صابر الغزالي', 1, '2113', card: false, goods: true, profit: 0),
      c(68, 'رغدة طلعت', 4, '2166', card: true, goods: true, profit: 234),
      c(69, 'نبيل حجازي', 7, '2219', card: true, goods: true, profit: 251),
      c(70, 'ولاء سامي', 3, '2272', card: false, goods: false, profit: 0),
      c(71, 'أيمن الفولي', 6, '2325', card: true, goods: true, profit: 85),
      c(72, 'هدير ماجد', 2, '2378', card: true, goods: true, profit: 102),
      c(73, 'توفيق عابد', 5, '2431', card: false, goods: true, profit: 0),
      c(74, 'سهر الدمرداش', 1, '2484', card: true, goods: false, profit: 0),
      c(75, 'رمضان عواد', 4, '2537', card: true, goods: true, profit: 153),
    ];
    final bytes = await buildReportPdf(
      customers: list,
      year: 2026,
      month: 11,
      logoPng: File('assets/logo_navy.png').readAsBytesSync(),
      pixelRatio: 2.5,
    );
    File('/tmp/report.pdf').writeAsBytesSync(bytes);
    // Same ZIP the app's export produces, so its contents can be inspected.
    final zip = encodeBackup(list, extra: {'sakar-w-zeit-report-2026-11.pdf': bytes});
    File('/tmp/export-sample.zip').writeAsBytesSync(zip);
  });
}
