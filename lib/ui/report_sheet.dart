import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'style.dart';

const editProfitSvg =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#1B365D" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4.5 19.5l.9-4.2L16.1 4.6a2.1 2.1 0 0 1 3 3L8.7 18.6z"/><path d="M14.6 6.1l3.3 3.3"/></svg>';

enum ReportAction { editProfit }

/// Opened from the profit chip on a card. The report itself is printed from
/// the profit page only; here the profit can be edited.
Future<ReportAction?> showReportSheet(BuildContext context) =>
    showGeneralDialog<ReportAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x333A2F26),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .12), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
      pageBuilder: (_, __, ___) => const _ReportCard(),
    );

class _ReportCard extends StatelessWidget {
  const _ReportCard();

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .86),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white),
                      ),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 4,
                              decoration: BoxDecoration(
                                color: ring,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text('الربح',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: ink)),
                            const SizedBox(height: 10),
                            _row(context),
                          ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _row(BuildContext context) => InkWell(
        key: const Key('report-edit-profit'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).pop(ReportAction.editProfit),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            color: tileOff,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: line),
          ),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: line),
              ),
              child: svg(editProfitSvg, 21),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تعديل الربح',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: ink)),
                  SizedBox(height: 2),
                  Text('تغيير قيمة الربح المسجّلة للعميل',
                      style: TextStyle(fontSize: 11.5, color: muted)),
                ],
              ),
            ),
          ]),
        ),
      );
}
