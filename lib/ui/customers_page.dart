import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgPicture;

import '../data/customer.dart';
import '../data/customer_db.dart';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import '../data/backup.dart';
import '../data/pdf_report.dart';
import 'backup_sheet.dart';
import 'month_picker.dart';
import 'report_sheet.dart';
import 'customer_form_dialog.dart';
import 'delete_dialog.dart';
import '../data/updater.dart';
import 'icons.dart';
import 'profit_ui.dart';
import 'style.dart';

enum Filter { all, completed, cardPending, cardDone, goodsPending, goodsDone }

const _filterLabels = {
  Filter.all: 'الكل',
  Filter.completed: 'مكتمل',
  Filter.cardPending: 'بطاقة غير مضروبة',
  Filter.cardDone: 'بطاقة مضروبة',
  Filter.goodsPending: 'غير مستلم البضاعة',
  Filter.goodsDone: 'مستلم البضاعة',
};

/// A customer plus the search keys, worked out once at load time.
class _Entry {
  final Customer customer;
  final String nameLower;
  _Entry(this.customer) : nameLower = customer.name.toLowerCase();
}

sealed class _Item {
  const _Item();
}

class _TopItem extends _Item {
  const _TopItem();
}

class _SearchItem extends _Item {
  const _SearchItem();
}

class _ChipsItem extends _Item {
  const _ChipsItem();
}

class _CounterItem extends _Item {
  const _CounterItem();
}

class _CustomerItem extends _Item {
  final _Entry entry;
  const _CustomerItem(this.entry);
}

class _LogoItem extends _Item {
  const _LogoItem();
}

class _EmptyItem extends _Item {
  final String text;
  const _EmptyItem(this.text);
}

class CustomersPage extends StatefulWidget {
  /// Only for tests/screenshots: skips the database when set.
  final List<Customer>? seed;
  const CustomersPage({super.key, this.seed});
  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final _db = CustomerDb.instance;
  final _searchCtrl = TextEditingController();
  List<_Entry> _entries = [];
  List<_Item> _items = const [];
  String _query = '';
  Filter _filter = Filter.all;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    List<Customer> list = [];
    try {
      list = widget.seed ?? await _db.all();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _entries = [for (final c in list) _Entry(c)];
      _refilter();
    });
  }

  /// Filters in memory; only the visible rows are ever built.
  void _refilter() {
    final q = _query.trim().toLowerCase();
    final items = <_Item>[
      const _TopItem(),
      const _SearchItem(),
      const _ChipsItem(),
      const _CounterItem(),
    ];
    var shown = 0;
    final ordered = [
      ..._entries.where((e) => !e.customer.complete),
      ..._entries.where((e) => e.customer.complete),
    ];
    for (final e in ordered) {
      final c = e.customer;
      if (q.isNotEmpty &&
          !e.nameLower.contains(q) &&
          c.familySize.toString() != q) {
        continue;
      }
      final ok = switch (_filter) {
        Filter.all => true,
        Filter.completed => c.cardReceived && c.goodsDelivered,
        Filter.cardPending => !c.cardReceived,
        Filter.cardDone => c.cardReceived,
        Filter.goodsPending => !c.goodsDelivered,
        Filter.goodsDone => c.goodsDelivered,
      };
      if (ok) {
        items.add(_CustomerItem(e));
        shown++;
      }
    }
    if (shown > 0) items.add(const _LogoItem());
    if (shown == 0) {
      items.add(
        _EmptyItem(
          _query.trim().isEmpty && _filter == Filter.all
              ? 'لا يوجد عملاء بعد'
              : 'لا توجد نتائج مطابقة',
        ),
      );
    }
    _shown = shown;
    _items = items;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14),
        ),
        backgroundColor: ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Flips one flag in place: one row rebuilds, one column updates.
  Future<void> _toggle(_Entry e, {required bool card}) async {
    final i = _entries.indexOf(e);
    if (i < 0) return;
    final c = e.customer;
    if ((card && c.cardReceived) || (!card && c.goodsDelivered)) {
      final ok = await _confirmUntick(card: card);
      if (ok != true || !mounted) return;
    }
    var next = card
        ? c.copyWith(cardReceived: !c.cardReceived)
        : c.copyWith(goodsDelivered: !c.goodsDelivered);
    // Both checks ticked: the card only completes once profit is recorded.
    // Cancelling leaves everything as it was (the last tick is not kept).
    final completing =
        next.cardReceived &&
        next.goodsDelivered &&
        !(c.cardReceived && c.goodsDelivered);
    if (completing) {
      final v = await showProfitDialog(context, next, required: true);
      if (v == null || !mounted) return;
      next = next.copyWith(profit: v);
    }
    final j = _entries.indexWhere(
      (x) => x.customer.id == c.id && x.customer.createdAt == c.createdAt,
    );
    if (j < 0) return;
    final prev = _entries[j];
    setState(() {
      _entries[j] = _Entry(next);
      _refilter();
    });
    if (widget.seed != null || c.id == null) return;
    try {
      if (completing) {
        await _db.saveComplete(c.id!, next.profit);
      } else {
        await _db.setFlag(
          c.id!,
          card ? 'card_received' : 'goods_delivered',
          card ? next.cardReceived : next.goodsDelivered,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entries[j] = prev;
        _refilter();
      });
    }
  }

  Future<bool?> _confirmUntick({required bool card}) => showDialog<bool>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 34),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                card ? 'إلغاء علامة البطاقة؟' : 'إلغاء علامة البضاعة؟',
                style: const TextStyle(fontSize: 18, color: ink),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: const Key('untick-yes'),
                      onTap: () => Navigator.pop(ctx, true),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: navy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'نعم، إلغاء',
                          style: TextStyle(fontSize: 15.5, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, false),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: line),
                        ),
                        child: const Text(
                          'رجوع',
                          style: TextStyle(fontSize: 15.5, color: ink),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  bool _checking = false;

  /// Tapping the title checks GitHub for a newer release and installs it.
  Future<void> _checkUpdate() async {
    if (_checking) return;
    _checking = true;
    _toast('جارٍ التحقق من التحديثات...');
    try {
      final current = await currentVersion();
      final rel = await fetchLatestRelease();
      if (rel == null) {
        _toast('تعذر الاتصال. تحقق من الإنترنت وحاول تاني');
        return;
      }
      if (compareVersions(rel.version, current) <= 0) {
        _toast('أنت على أحدث إصدار (v$current)');
        return;
      }
      final url = rel.apkUrl;
      if (url == null) {
        _toast('التحديث v${rel.version} غير متاح للتحميل');
        return;
      }
      _toast('جارٍ تنزيل التحديث v${rel.version}...');
      final file = await downloadApk(url, rel.version);
      final status = await installApk(file.path);
      if (status == 'needPermission') {
        _toast(
          'فعّل «تثبيت تطبيقات غير معروفة» لهذا التطبيق ثم اضغط العنوان مرة أخرى',
        );
      } else if (status == 'installed') {
        _toast('تم تنزيل التحديث، أكمل التثبيت من النافذة');
      } else {
        _toast('تعذر فتح المُثبِّت. جرّب تاني');
      }
    } catch (_) {
      _toast('تعذر إكمال التحديث');
    } finally {
      _checking = false;
    }
  }

  /// Tapping the profit chip: the report lives here, plus profit editing.
  Future<void> _profitMenu(_Entry e) async {
    final action = await showReportSheet(context);
    if (action == null || !mounted) return;
    if (action == ReportAction.report) {
      await _exportReport();
    } else {
      await _profit(e);
    }
  }

  Future<void> _profit(_Entry e) async {
    final v = await showProfitDialog(context, e.customer);
    if (v == null || !mounted) return;
    final i = _entries.indexOf(e);
    if (i < 0) return;
    final next = e.customer.copyWith(profit: v);
    setState(() {
      _entries[i] = _Entry(next);
      _refilter();
    });
    if (widget.seed != null || next.id == null) return;
    try {
      await _db.setProfit(next.id!, v);
    } catch (_) {}
  }

  void _openTotal() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          ProfitPage(
        customers: [for (final e in _entries) e.customer],
        onPrintReport: _exportReport,
      ),
    ),
  );

  Future<void> _add() async {
    final added = await showAddCustomerDialog(context);
    if (added == null || !mounted) return;
    setState(() {
      _entries.add(_Entry(added));
      _refilter();
    });
  }

  /// Long press on the add button: export or import a ZIP backup.
  Future<void> _backupMenu() async {
    final action = await showBackupSheet(context);
    if (action == null || !mounted) return;
    switch (action) {
      case BackupAction.export:
        await _exportBackup();
      case BackupAction.import:
        await _importBackup();
    }
  }

  /// Builds the PDF for one month from the bundled font and logo.
  Future<Uint8List> _report(List<Customer> list, DateTime month) async {
    final logo = await rootBundle.load('assets/logo_navy.png');
    return buildReportPdf(
      customers: list,
      year: month.year,
      month: month.month,
      logoPng: logo.buffer.asUint8List(),
      pixelRatio: 2,
    );
  }

  static String _stamp(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';

  Future<void> _exportBackup() async {
    final list = [for (final e in _entries) e.customer];
    if (list.isEmpty) {
      _toast('مفيش عملاء تتصدر');
      return;
    }
    try {
      final now = DateTime.now();
      final ok = await saveBackupFile(
        'sakar-w-zeit-${_stamp(now)}.zip',
        encodeBackup(list, now: now),
      );
      _toast(ok ? 'تم تصدير ${list.length} عميل في ملف ZIP' : 'تم الإلغاء');
    } on BackupException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('تعذر التصدير');
    }
  }

  Future<void> _exportReport() async {
    final list = [for (final e in _entries) e.customer];
    if (list.isEmpty) {
      _toast('مفيش عملاء يتعمل عنهم تقرير');
      return;
    }
    final month = await showMonthPicker(context, DateTime.now());
    if (month == null || !mounted) return;
    try {
      final pdf = await _report(list, month);
      final name = 'sakar-w-zeit-report-'
          '${month.year}-${_two(month.month)}.pdf';
      final ok = await saveBackupFile(name, pdf);
      _toast(ok
          ? 'تم حفظ تقرير ${arabicMonths[month.month - 1]} ${month.year}'
          : 'تم الإلغاء');
    } catch (_) {
      _toast('تعذر إنشاء التقرير');
    }
  }

  Future<void> _importBackup() async {
    try {
      final bytes = await pickBackupFile();
      if (bytes == null || !mounted) return;
      final incoming = decodeBackup(bytes);
      if (!mounted) return;
      if (incoming.isEmpty) {
        _toast('الملف مفيهوش عملاء');
        return;
      }
      final existing = _entries.length;
      final mode = await showImportModeDialog(context, incoming.length, existing);
      if (mode == null || !mounted) return;
      if (mode == ImportMode.replace) {
        await _db.replaceAll(incoming);
        await _load();
        _toast('تم استبدال البيانات بـ ${incoming.length} عميل');
        return;
      }
      final seen = {for (final e in _entries) customerKey(e.customer)};
      final fresh = [for (final c in incoming) if (seen.add(customerKey(c))) c];
      final skipped = incoming.length - fresh.length;
      if (fresh.isNotEmpty) await _db.insertAll(fresh);
      await _load();
      _toast(skipped == 0
          ? 'تمت إضافة ${fresh.length} عميل'
          : 'تمت إضافة ${fresh.length} عميل، و$skipped موجودين بالفعل');
    } on BackupException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('تعذر الاستيراد');
    }
  }

  static String _two(int v) => v < 10 ? '0$v' : '$v';

  Future<void> _edit(_Entry e) async {
    final res = await showEditCustomerDialog(context, e.customer);
    if (res == null || !mounted) return;
    final i = _entries.indexWhere((x) => x.customer.id == res.customer.id);
    if (res.deleted) {
      if (i >= 0) {
        setState(() {
          _entries.removeAt(i);
          _refilter();
        });
      }
      return;
    }
    if (i >= 0) {
      setState(() {
        _entries[i] = _Entry(res.customer);
        _refilter();
      });
    }
  }

  Future<void> _delete(_Entry e) async {
    final c = e.customer;
    final ok = await showDeleteDialog(context, c.name);
    if (ok != true || !mounted) return;
    if (widget.seed == null && c.id != null) {
      try {
        await _db.delete(c.id!);
      } catch (_) {}
    }
    final i = _entries.indexOf(e);
    if (i >= 0) {
      setState(() {
        _entries.removeAt(i);
        _refilter();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: bg,
      body: ListView.builder(
        padding: EdgeInsets.only(top: top > 2.5 ? top - 2.5 : 0, bottom: 28),
        itemCount: _items.length,
        itemBuilder: (_, i) => switch (_items[i]) {
          _TopItem() => _top(),
          _SearchItem() => _search(),
          _ChipsItem() => _chips(),
          _CounterItem() => _counter(),
          _CustomerItem(:final entry) => _card(entry),
          _LogoItem() => const _Logo(),
          _EmptyItem(:final text) => Padding(
            padding: const EdgeInsets.only(top: 80),
            child: Center(
              child: Text(
                text,
                style: const TextStyle(color: muted, fontSize: 15),
              ),
            ),
          ),
        },
      ),
    );
  }

  /// Brown add button at the far right (first in RTL), like the prototype.
  Widget _top() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
    child: Row(
      children: [
        GestureDetector(
          key: const Key('appTitle'),
          onTap: _checkUpdate,
          behavior: HitTestBehavior.opaque,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'سكر و زيت',
              style: TextStyle(
                fontSize: 22,
                color: navy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const Spacer(),
        // Both round buttons sit together on the left.
        GestureDetector(
          key: const Key('totalButton'),
          onTap: _openTotal,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: navy, width: 1.5),
            ),
            child: svg(coinSvg, 20),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          key: const Key('addButton'),
          onTap: _add,
          onLongPress: _backupMenu,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                svg(plusSvg, 13),
                const SizedBox(width: 5),
                const Text(
                  'إضافة عميل',
                  style: TextStyle(fontSize: 12.5, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _search() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          svg(searchSvg, 18),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
                _refilter();
              }),
              style: const TextStyle(fontSize: 14, color: ink),
              decoration: const InputDecoration(
                hintText: 'ابحث بالاسم أو عدد الأفراد',
                hintStyle: TextStyle(fontSize: 14, color: muted),
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chips() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SingleChildScrollView(
      key: const Key('chips-strip'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final f in Filter.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: GestureDetector(
                key: Key('chip-${f.name}'),
                onTap: () => setState(() {
                  _filter = f;
                  _refilter();
                }),
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
                  decoration: BoxDecoration(
                    color: f == _filter ? navy : Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: f == _filter ? navy : line),
                  ),
                  child: Text(
                    _filterLabels[f]!,
                    textHeightBehavior: const TextHeightBehavior(
                      applyHeightToFirstAscent: false,
                      applyHeightToLastDescent: false,
                    ),
                    style: TextStyle(
                      height: 1.0,
                      fontSize: 12.5,
                      color: f == _filter ? Colors.white : ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _counter() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Text(
      'يعرض $_shown من ${_entries.length}',
      key: const Key('counters'),
      style: const TextStyle(fontSize: 12.5, color: muted),
    ),
  );

  /// Small check control inside the card: a compact circle (filled with a
  /// white check when on, a plain ring when off) over a tiny label.
  Widget _check(_Entry e, {required bool card}) {
    final c = e.customer;
    final k = c.id ?? c.createdAt;
    final on = card ? c.cardReceived : c.goodsDelivered;
    final color = card ? green : blue;
    final fog = c.complete;
    final tint = fog ? const Color(0xFF9AA0A6) : color;
    const locked = false;
    return Opacity(
      opacity: locked ? .35 : 1,
      child: GestureDetector(
        key: Key(card ? 'card-$k' : 'goods-$k'),
        onTap: () => _toggle(e, card: card),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? tint : Colors.white,
                shape: BoxShape.circle,
                border: on ? null : Border.all(color: ring, width: 2),
              ),
              child: on ? svg(checkWhiteSvg, 13) : null,
            ),
            const SizedBox(height: 4),
            Text(
              card ? 'البطاقة' : 'البضاعة',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: on ? tint : muted),
            ),
          ],
        ),
      ),
    );
  }

  /// Long-press menu on a card: edit opens the form, delete asks first.
  Future<void> _menu(_Entry e) async {
    final act = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              key: const Key('menu-edit'),
              onTap: () => Navigator.pop(ctx, 'edit'),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: const SizedBox(
                height: 48,
                width: double.infinity,
                child: Center(
                  child: Text(
                    'تعديل',
                    style: TextStyle(fontSize: 14.5, color: ink),
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: line),
            InkWell(
              key: const Key('menu-del'),
              onTap: () => Navigator.pop(ctx, 'del'),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: const SizedBox(
                height: 48,
                width: double.infinity,
                child: Center(
                  child: Text(
                    'حذف',
                    style: TextStyle(fontSize: 14.5, color: red),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (act == 'edit') await _edit(e);
    if (act == 'del') await _delete(e);
  }

  /// One label/value detail line; labels share a fixed width so colons and
  /// values line up across lines.
  Widget _detail(String label, String value, bool fog, {bool ltr = false}) {
    final labelColor = fog ? const Color(0xFF9AA0A6) : muted;
    final valueColor = fog ? const Color(0xFF8A9096) : ink;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: TextStyle(fontSize: 11, color: labelColor, height: 1.2),
            ),
            const SizedBox(width: 4),
            Directionality(
              textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: ltr ? 12 : 11,
                  color: ltr ? valueColor : labelColor,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Small money chip next to the name; shows the saved amount once set.
  /// True when the customer was added during the current month.
  static bool _addedThisMonth(Customer c) {
    if (c.createdAt <= 0) return false;
    final d = DateTime.fromMillisecondsSinceEpoch(c.createdAt);
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }

  /// Small pill marking a customer added this month.
  Widget _newBadge() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        decoration: BoxDecoration(
          color: const Color(0x141B365D),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: const Color(0x331B365D)),
        ),
        child: const Text(
          'جديد',
          style: TextStyle(
            fontSize: 9,
            color: navy,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
        ),
      );

  Widget _profitChip(_Entry e) {
    final c = e.customer;
    final col = c.profit > 0
        ? profitGreen
        : (c.profit < 0 ? profitRed : const Color(0xFF1B365D));
    return Opacity(
      opacity: c.complete ? .6 : 1,
      child: GestureDetector(
        key: Key('profit-${c.id ?? c.createdAt}'),
        onTap: () => _profitMenu(e),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              svg(coinSvg, 13),
              const SizedBox(width: 3),
              Directionality(
                // A number reads left to right, so a minus stays before it.
                textDirection:
                    c.profit == 0 ? TextDirection.rtl : TextDirection.ltr,
                child: Text(
                  c.profit == 0 ? 'الربح' : signed(c.profit),
                  style: TextStyle(
                    fontSize: 10,
                    color: c.profit == 0 ? muted : col,
                    fontWeight:
                        c.profit == 0 ? FontWeight.w400 : FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(_Entry e) {
    final c = e.customer;
    final k = c.id ?? c.createdAt;
    return Padding(
      key: ValueKey('row-$k'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 7),
      child: GestureDetector(
        onLongPress: () => _edit(e),
        child: Container(
          decoration: BoxDecoration(
            color: c.complete
                ? const Color(0xFFE6E8EA)
                : (c.goodsDelivered
                      ? blueBg
                      : (c.cardReceived
                            ? const Color(0xFFEAF8EF)
                            : Colors.white)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: c.complete
                  ? const Color(0xFFD3D6D9)
                  : (c.goodsDelivered
                        ? const Color(0xFFC9DCF7)
                        : (c.cardReceived ? const Color(0xFFCDEBD8) : line)),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(9, 10, 9, 10),
          child: Row(
            children: [
              // Rightmost in RTL: the card-received check.
              _check(e, card: true),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              color: c.complete ? const Color(0xFF8A9096) : ink,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (_addedThisMonth(c)) ...[
                          const SizedBox(width: 6),
                          _newBadge(),
                        ],
                        const SizedBox(width: 6),
                        _profitChip(e),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: _detail(
                            'عدد الأفراد:',
                            '${c.familySize}',
                            c.complete,
                          ),
                        ),
                        Expanded(
                          flex: 6,
                          child: _detail(
                            'الرقم السري:',
                            c.pin,
                            c.complete,
                            ltr: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              // Leftmost in RTL: the goods-delivered check.
              _check(e, card: false),
            ],
          ),
        ),
      ),
    );
  }
}

/// The owner's signature logo at the end of the list (bundled, offline).
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Center(
          child: SvgPicture.asset(
            'assets/logo_navy.svg',
            width: 105,
            height: 42,
          ),
        ),
      );
}
