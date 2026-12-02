import 'package:flutter/material.dart';

import '../data/customer.dart';
import '../data/customer_db.dart';
import 'customer_form_dialog.dart';
import 'delete_dialog.dart';
import 'icons.dart';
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
    for (final e in _entries) {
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
    // Card received must come first: goods stay locked until then.
    if (!card && !c.cardReceived) return;
    final clearGoods = card && c.cardReceived && c.goodsDelivered;
    final next = card
        ? c.copyWith(
            cardReceived: !c.cardReceived,
            goodsDelivered: clearGoods ? false : c.goodsDelivered,
          )
        : c.copyWith(goodsDelivered: !c.goodsDelivered);
    setState(() {
      _entries[i] = _Entry(next);
      _refilter();
    });
    if (widget.seed != null || c.id == null) return;
    try {
      await _db.setFlag(
        c.id!,
        card ? 'card_received' : 'goods_delivered',
        card ? next.cardReceived : next.goodsDelivered,
      );
      if (clearGoods) await _db.setFlag(c.id!, 'goods_delivered', false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entries[i] = e;
        _refilter();
      });
    }
  }

  Future<void> _add() async {
    final added = await showAddCustomerDialog(context);
    if (added == null || !mounted) return;
    setState(() {
      _entries.add(_Entry(added));
      _refilter();
    });
  }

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
        padding: EdgeInsets.only(top: top + 4, bottom: 28),
        itemCount: _items.length,
        itemBuilder: (_, i) => switch (_items[i]) {
          _TopItem() => _top(),
          _SearchItem() => _search(),
          _ChipsItem() => _chips(),
          _CounterItem() => _counter(),
          _CustomerItem(:final entry) => _card(entry),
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
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    child: Row(
      children: [
        GestureDetector(
          key: const Key('addButton'),
          onTap: _add,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                svg(plusSvg, 16),
                const SizedBox(width: 7),
                const Text(
                  'إضافة عميل',
                  style: TextStyle(fontSize: 14.5, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _search() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final f in Filter.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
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
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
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
    final fog = c.goodsDelivered;
    final tint = fog ? const Color(0xFF9AA0A6) : color;
    final locked = !card && !c.cardReceived;
    return Opacity(
      opacity: locked ? .35 : 1,
      child: GestureDetector(
        key: Key(card ? 'card-$k' : 'goods-$k'),
        onTap: () => _toggle(e, card: card),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 48,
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
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(fontSize: 12.5, color: labelColor, height: 1.2),
          ),
        ),
        Flexible(
          child: Directionality(
            textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: ltr ? 13.5 : 12.5,
                color: ltr ? valueColor : labelColor,
                fontWeight: ltr ? FontWeight.w400 : FontWeight.w400,
                height: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(_Entry e) {
    final c = e.customer;
    final k = c.id ?? c.createdAt;
    return Padding(
      key: ValueKey('row-$k'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GestureDetector(
        onLongPress: () => _menu(e),
        child: Container(
          decoration: BoxDecoration(
            color: c.goodsDelivered
                ? const Color(0xFFE6E8EA)
                : (c.cardReceived ? const Color(0xFFEAF8EF) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: c.goodsDelivered
                  ? const Color(0xFFD3D6D9)
                  : (c.cardReceived ? const Color(0xFFCDEBD8) : line),
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Rightmost in RTL: the card-received check.
              _check(e, card: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        color: c.goodsDelivered ? const Color(0xFF8A9096) : ink,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    _detail(
                      'عدد الأفراد:',
                      '${c.familySize}',
                      c.goodsDelivered,
                    ),
                    const SizedBox(height: 4),
                    _detail('الرقم السري:', c.pin, c.goodsDelivered, ltr: true),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Leftmost in RTL: the goods-delivered check.
              _check(e, card: false),
            ],
          ),
        ),
      ),
    );
  }
}
