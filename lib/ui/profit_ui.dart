import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart' as fsvg;

import '../data/customer.dart';
import 'icons.dart';
import 'style.dart';

const profitGreen = Color(0xFF1F9D5A);
const profitRed = Color(0xFFD9453C);

String signed(int v) => v > 0 ? '+$v' : (v < 0 ? '-${-v}' : '0');

/// Small popup: type the profit, flip the sign with one button.
/// Returns the signed profit, or null when cancelled.
Future<int?> showProfitDialog(BuildContext context, Customer c,
        {bool required = false}) =>
    showGeneralDialog<int>(
      context: context,
      barrierDismissible: !required,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x473A2F26),
      transitionDuration: const Duration(milliseconds: 180),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: Tween(begin: .94, end: 1.0).animate(a), child: child),
      ),
      pageBuilder: (_, __, ___) =>
          PopScope(canPop: !required, child: _ProfitCard(customer: c, required: required)),
    );

class _ProfitCard extends StatefulWidget {
  final Customer customer;
  final bool required;
  const _ProfitCard({required this.customer, this.required = false});

  @override
  State<_ProfitCard> createState() => _ProfitCardState();
}

class _ProfitCardState extends State<_ProfitCard> {
  late final TextEditingController _ctrl;
  late bool _positive;

  @override
  void initState() {
    super.initState();
    final v = widget.customer.profit;
    _positive = v >= 0;
    _ctrl = TextEditingController(text: v == 0 ? '' : '${v.abs()}');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    if (widget.required && _ctrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('اكتب الربح الأول',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 14)),
        backgroundColor: ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        duration: const Duration(seconds: 2),
      ));
      return;
    }
    final n = int.tryParse(_ctrl.text.trim()) ?? 0;
    Navigator.pop(context, _positive ? n : -n);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final tint = _positive ? profitGreen : profitRed;
    return Material(
      type: MaterialType.transparency,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Padding(
            padding: EdgeInsets.fromLTRB(34, 20, 34, 20 + bottom),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: line),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.required ? 'سجّل الربح لإتمام العميل' : 'الربح',
                      style: const TextStyle(fontSize: 18, color: ink)),
                  const SizedBox(height: 4),
                  Text(widget.customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, color: muted)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCFBF9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: line),
                          ),
                          child: Center(
                            child: TextField(
                              key: const Key('profitField'),
                              controller: _ctrl,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.start,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(9),
                              ],
                              style: TextStyle(
                                  fontSize: 18,
                                  color: tint,
                                  fontWeight: FontWeight.w700),
                              decoration: const InputDecoration(
                                hintText: 'المبلغ',
                                hintStyle:
                                    TextStyle(fontSize: 13.5, color: muted),
                                border: InputBorder.none,
                                isCollapsed: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        key: const Key('signButton'),
                        onTap: () => setState(() => _positive = !_positive),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(_positive ? '+' : '−',
                              style: const TextStyle(
                                  fontSize: 28,
                                  height: 1.1,
                                  color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(
                      child: GestureDetector(
                        key: const Key('profitSave'),
                        onTap: _save,
                        child: Container(
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: navy,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('حفظ',
                              style: TextStyle(
                                  fontSize: 15.5, color: Colors.white)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: line),
                          ),
                          child: const Text('إلغاء',
                              style: TextStyle(fontSize: 15.5, color: ink)),
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Total profit across all customers, plus who contributed.
class ProfitPage extends StatelessWidget {
  final List<Customer> customers;
  final Future<void> Function()? onPrintReport;
  const ProfitPage({super.key, required this.customers, this.onPrintReport});

  @override
  Widget build(BuildContext context) {
    final total = customers.fold<int>(0, (a, c) => a + c.profit);
    final rows = customers.where((c) => c.profit != 0).toList()
      ..sort((a, b) => b.profit.compareTo(a.profit));
    final tint = total > 0 ? profitGreen : (total < 0 ? profitRed : muted);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Row(
                  children: [
                    GestureDetector(
                      key: const Key('profitBack'),
                      onTap: () => Navigator.pop(context),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: line),
                        ),
                        child: svg(backSvg, 20),
                      ),
                    ),
                    const Expanded(
                      child: Text('إجمالي الربح',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, color: ink)),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: line),
                  ),
                  child: Column(children: [
                    svg(coinSvg, 21),
                    const SizedBox(height: 8),
                    const Text('إجمالي الربح من كل العملاء',
                        style: TextStyle(fontSize: 12.5, color: muted)),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(signed(total),
                          key: const Key('profitTotal'),
                          style: TextStyle(
                              fontSize: 31,
                              color: tint,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              ),
              if (onPrintReport != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: GestureDetector(
                    key: const Key('printReport'),
                    onTap: onPrintReport,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset('assets/pdf_icon.png',
                              height: 21, filterQuality: FilterQuality.high),
                          const SizedBox(width: 8),
                          const Text('طباعة التقرير',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: rows.isEmpty
                    ? const Center(
                        child: Text('لا يوجد ربح مسجل بعد',
                            style: TextStyle(color: muted, fontSize: 15)))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: rows.length,
                        itemBuilder: (_, i) {
                          final c = rows[i];
                          final col = c.profit > 0 ? profitGreen : profitRed;
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Container(
                              height: 48,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: line),
                              ),
                              child: Row(children: [
                                Expanded(
                                  child: Text(c.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 14.5, color: ink)),
                                ),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(signed(c.profit),
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: col,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: Center(
                  child: fsvg.SvgPicture.asset(
                    'assets/logo_navy.svg',
                    width: 105,
                    height: 42,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
