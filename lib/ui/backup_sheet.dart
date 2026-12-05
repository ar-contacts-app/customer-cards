import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'style.dart';

const exportSvg =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#1B365D" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 16V4"/><path d="M7 9l5-5 5 5"/><path d="M4 15v3.5A1.5 1.5 0 0 0 5.5 20h13a1.5 1.5 0 0 0 1.5-1.5V15"/></svg>';
const importSvg =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#1B365D" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 4v12"/><path d="M7 11l5 5 5-5"/><path d="M4 15v3.5A1.5 1.5 0 0 0 5.5 20h13a1.5 1.5 0 0 0 1.5-1.5V15"/></svg>';

enum BackupAction { export, import }

/// Glass sheet opened by a long press on the add button.
Future<BackupAction?> showBackupSheet(BuildContext context) =>
    showGeneralDialog<BackupAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x333A2F26),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .12),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
          child: child,
        ),
      ),
      pageBuilder: (_, __, ___) => const _BackupCard(),
    );

class _BackupCard extends StatelessWidget {
  const _BackupCard();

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
                    color: Colors.white.withValues(alpha: .82),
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
                      const SizedBox(height: 14),
                      _row(
                        context,
                        BackupAction.export,
                        exportSvg,
                        'تصدير',
                        'نسخة كاملة من العملاء والعلامات والأرباح',
                      ),
                      const SizedBox(height: 8),
                      _row(
                        context,
                        BackupAction.import,
                        importSvg,
                        'استيراد',
                        'استرجاع نسخة محفوظة على الموبايل',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _row(
    BuildContext context,
    BackupAction a,
    String icon,
    String title,
    String sub,
  ) => InkWell(
    key: Key('backup-${a.name}'),
    borderRadius: BorderRadius.circular(16),
    onTap: () => Navigator.of(context).pop(a),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: tileOff,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: line),
            ),
            child: svg(icon, 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 11.5, color: muted)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

enum ImportMode { merge, replace }

/// Asks how the imported customers join the ones already on the phone.
Future<ImportMode?> showImportModeDialog(
  BuildContext context,
  int fileCount,
  int existing,
) => showGeneralDialog<ImportMode>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'إغلاق',
  barrierColor: const Color(0x473A2F26),
  transitionDuration: const Duration(milliseconds: 180),
  transitionBuilder: (_, a, __, child) => FadeTransition(
    opacity: a,
    child: ScaleTransition(
      scale: Tween(begin: .94, end: 1.0).animate(a),
      child: child,
    ),
  ),
  pageBuilder: (_, __, ___) =>
      _ModeCard(fileCount: fileCount, existing: existing),
);

class _ModeCard extends StatelessWidget {
  final int fileCount;
  final int existing;
  const _ModeCard({required this.fileCount, required this.existing});

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: line),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEAF1FB),
                    shape: BoxShape.circle,
                  ),
                  child: svg(importSvg, 26),
                ),
                const SizedBox(height: 14),
                Text(
                  'استيراد $fileCount عميل؟',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  existing == 0
                      ? 'الملف سليم. تحب أضيفهم؟'
                      : 'عندك $existing عميل بالفعل. تحب أضيف الجديد بس، ولا أستبدل الكل بالملف؟',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: brown,
                  ),
                ),
                const SizedBox(height: 18),
                _btn(
                  context,
                  key: 'import-merge',
                  label: 'إضافة الجديد بس',
                  color: navy,
                  textColor: Colors.white,
                  result: ImportMode.merge,
                ),
                const SizedBox(height: 9),
                _btn(
                  context,
                  key: 'import-replace',
                  label: 'استبدال الكل',
                  color: const Color(0xFFFBE9E7),
                  textColor: red,
                  result: ImportMode.replace,
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(fontSize: 13.5, color: muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _btn(
    BuildContext context, {
    required String key,
    required String label,
    required Color color,
    required Color textColor,
    required ImportMode result,
  }) => SizedBox(
    width: double.infinity,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key(key),
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).pop(result),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    ),
  );
}
