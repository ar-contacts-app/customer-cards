import 'package:flutter/material.dart';
import 'icons.dart';
import 'style.dart';

/// Confirm card for deleting a customer. Returns true when confirmed.
Future<bool?> showDeleteDialog(BuildContext context, String name) =>
    showGeneralDialog<bool>(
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
      pageBuilder: (_, __, ___) => _DeleteCard(name: name),
    );

class _DeleteCard extends StatelessWidget {
  final String name;
  const _DeleteCard({required this.name});

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: line),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: Color(0xFFFBE9E7), shape: BoxShape.circle),
                    child: svg(trashSvg, 25),
                  ),
                  const SizedBox(height: 14),
                  const Text('حذف العميل؟',
                      style: TextStyle(fontSize: 18, color: ink)),
                  const SizedBox(height: 6),
                  Text(name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: muted)),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context, true),
                        child: Container(
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('نعم، احذف',
                              style: TextStyle(
                                  fontSize: 15.5, color: Colors.white)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context, false),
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
                ]),
              ),
            ),
          ),
        ),
      );
}
