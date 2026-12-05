import 'package:flutter/material.dart';
import '../data/pdf_report.dart';
import 'style.dart';

/// Picks the month a report is about. Returns the first day of that month.
Future<DateTime?> showMonthPicker(BuildContext context, DateTime initial) =>
    showGeneralDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x473A2F26),
      transitionDuration: const Duration(milliseconds: 180),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: Tween(begin: .94, end: 1.0).animate(a), child: child),
      ),
      pageBuilder: (_, __, ___) => _MonthCard(initial: initial),
    );

class _MonthCard extends StatefulWidget {
  final DateTime initial;
  const _MonthCard({required this.initial});

  @override
  State<_MonthCard> createState() => _MonthCardState();
}

const _chevronRight =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#5C4A3D" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"/></svg>';
const _chevronLeft =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#5C4A3D" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 5l-7 7 7 7"/></svg>';

class _MonthCardState extends State<_MonthCard> {
  late int _year = widget.initial.year;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: line),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('تقرير شهر',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: ink)),
                  const SizedBox(height: 2),
                  const Text('اختار الشهر اللي التقرير عنه',
                      style: TextStyle(fontSize: 11.5, color: muted)),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _arrow(
                      key: 'month-prev',
                      data: _chevronRight,
                      onTap: () => setState(() => _year--),
                    ),
                    Text('$_year',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: ink)),
                    _arrow(
                      key: 'month-next',
                      data: _chevronLeft,
                      onTap: () => setState(() => _year++),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var m = 1; m <= 12; m++)
                        _chip(
                          context,
                          m,
                          _year == widget.initial.year &&
                              m == widget.initial.month,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إلغاء',
                        style: TextStyle(fontSize: 13, color: muted)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _arrow(
          {required String key,
          required String data,
          required VoidCallback onTap}) =>
      Material(
        color: tileOff,
        shape: const CircleBorder(),
        child: InkWell(
          key: Key(key),
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: svg(data, 16),
          ),
        ),
      );

  Widget _chip(BuildContext context, int m, bool current) => Material(
        color: current ? navy.withValues(alpha: .08) : tileOff,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: Key('month-$m'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => Navigator.of(context).pop(DateTime(_year, m, 1)),
          child: Container(
            width: 78,
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: current ? navy : line),
            ),
            child: Text(
              arabicMonths[m - 1],
              style: TextStyle(
                fontSize: 12.5,
                color: current ? navy : ink,
                fontWeight: current ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ),
      );
}
