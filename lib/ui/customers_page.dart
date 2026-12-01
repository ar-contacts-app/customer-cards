import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/customer.dart';
import '../data/customer_db.dart';
import 'customer_form_dialog.dart';
import 'glass.dart';
import 'icons.dart';

enum Filter { all, cardPending, cardDone, goodsPending, goodsDone }

const _filterLabels = {
  Filter.all: 'الكل',
  Filter.cardPending: 'البطاقة لم تُستلم',
  Filter.cardDone: 'البطاقة مستلمة',
  Filter.goodsPending: 'البضاعة لم تُسلَّم',
  Filter.goodsDone: 'البضاعة مسلَّمة',
};

const _green = Color(0xFF2E9E63);

/// A customer plus the search key, worked out once at load time instead of on
/// every frame.
class _Entry {
  final Customer customer;
  final String nameLower;
  _Entry(this.customer) : nameLower = customer.name.toLowerCase();
}

sealed class _Item {
  const _Item();
}

class _HeaderItem extends _Item {
  const _HeaderItem();
}

class _SearchItem extends _Item {
  const _SearchItem();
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
  List<_Item> _items = const [_HeaderItem(), _SearchItem(), _EmptyItem('')];
  String _query = '';
  Filter _filter = Filter.all;
  bool _menuOpen = false;
  final _filterLink = LayerLink();

  /// Ids (creation stamps before insert) of rows whose PIN is showing.
  final Set<int> _visiblePins = {};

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
    final items = <_Item>[const _HeaderItem(), const _SearchItem()];
    for (final e in _entries) {
      if (q.isNotEmpty && !e.nameLower.contains(q)) continue;
      final c = e.customer;
      final ok = switch (_filter) {
        Filter.all => true,
        Filter.cardPending => !c.cardReceived,
        Filter.cardDone => c.cardReceived,
        Filter.goodsPending => !c.goodsDelivered,
        Filter.goodsDone => c.goodsDelivered,
      };
      if (ok) items.add(_CustomerItem(e));
    }
    if (items.length == 2) {
      items.add(_EmptyItem(
        _query.trim().isEmpty && _filter == Filter.all
            ? 'لا يوجد عملاء بعد'
            : 'لا توجد نتائج مطابقة',
      ));
    }
    _items = items;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 14)),
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      duration: const Duration(seconds: 3),
    ));
  }

  /// Flips one flag in place: one row rebuilds, one column updates.
  Future<void> _toggle(_Entry e, {required bool card}) async {
    final i = _entries.indexOf(e);
    if (i < 0) return;
    final c = e.customer;
    final next = card
        ? c.copyWith(cardReceived: !c.cardReceived)
        : c.copyWith(goodsDelivered: !c.goodsDelivered);
    setState(() {
      _entries[i] = _Entry(next);
      _refilter();
    });
    if (widget.seed != null || c.id == null) return;
    try {
      await _db.setFlag(c.id!, card ? 'card_received' : 'goods_delivered',
          card ? next.cardReceived : next.goodsDelivered);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entries[i] = e;
        _refilter();
      });
    }
  }

  Future<void> _copyPin(Customer c) async {
    if (c.pin.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: c.pin));
    _toast('تم نسخ الرقم السري');
  }

  void _togglePinVisible(Customer c) {
    final k = c.id ?? c.createdAt;
    setState(() {
      if (!_visiblePins.remove(k)) _visiblePins.add(k);
    });
  }

  Future<void> _add() async {
    final added = await showAddCustomerDialog(context);
    if (added == null || !mounted) return;
    setState(() {
      _entries.add(_Entry(added));
      _refilter();
    });
  }

  /// Long-press opens the edit sheet; the sheet itself offers delete.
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

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppBackground(
        child: Stack(children: [
          // Lazy: only the rows on screen are built.
          ListView.builder(
            padding: EdgeInsets.only(top: top + 6, bottom: 110),
            itemCount: _items.length,
            itemBuilder: (_, i) => switch (_items[i]) {
              _HeaderItem() => _header(),
              _SearchItem() => _searchRow(),
              _CustomerItem(:final entry) => _card(entry),
              _EmptyItem(:final text) => Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Center(
                    child: Text(text,
                        style: const TextStyle(color: muted, fontSize: 15)),
                  ),
                ),
            },
          ),
          if (_menuOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _menuOpen = false),
              ),
            ),
          if (_menuOpen)
            Positioned(
              left: 0,
              top: 0,
              child: CompositedTransformFollower(
                link: _filterLink,
                showWhenUnlinked: false,
                targetAnchor: Alignment.bottomLeft,
                followerAnchor: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _filterMenu(),
                ),
              ),
            ),
          Positioned(
            left: 16,
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
            child: GestureDetector(
              key: const Key('addButton'),
              onTap: _add,
              child: Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: blue,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Color(0x263A70E8),
                        blurRadius: 3,
                        offset: Offset(0, 1)),
                  ],
                ),
                child: svg(plusSvg, 26),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header() {
    final total = _entries.length;
    final cards = _entries.where((e) => e.customer.cardReceived).length;
    final goods = _entries.where((e) => e.customer.goodsDelivered).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 18, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('دفتر العملاء',
            style: TextStyle(fontSize: 26, color: ink, height: 1.15)),
        const SizedBox(height: 5),
        Text('العملاء: $total · البطاقات المستلمة: $cards · البضائع المسلَّمة: $goods',
            key: const Key('counters'),
            style: const TextStyle(fontSize: 13, color: muted, height: 1.2)),
      ]),
    );
  }

  Widget _searchRow() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(children: [
          Expanded(
            child: Glass(
              height: 46,
              radius: 23,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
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
                      hintText: 'ابحث بالاسم',
                      hintStyle:
                          TextStyle(fontSize: 14, color: Color(0xFF5B6B86)),
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          CompositedTransformTarget(
            link: _filterLink,
            child: GestureDetector(
              key: const Key('filterButton'),
              onTap: () => setState(() => _menuOpen = !_menuOpen),
              child: Glass(
                height: 46,
                width: 46,
                radius: 23,
                child: Center(child: svg(filterSvg, 19)),
              ),
            ),
          ),
        ]),
      );

  Widget _filterMenu() => GestureDetector(
        onTap: () => setState(() => _menuOpen = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 210,
          height: 46 + 42 * _filterLabels.length + 8.0,
          child: Glass(
            radius: 26,
            opacity: .74,
            frost: true,
            blur: 24,
            child: Column(children: [
              SizedBox(
                height: 46,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الفلتر',
                          style: TextStyle(fontSize: 14, color: muted)),
                      svg(filterSvg, 18),
                    ],
                  ),
                ),
              ),
              for (final m in Filter.values)
                GestureDetector(
                  key: Key('filter-${m.name}'),
                  onTap: () => setState(() {
                    _filter = m;
                    _menuOpen = false;
                    _refilter();
                  }),
                  child: Container(
                    height: 42,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: m == _filter ? const Color(0xD9D6E2FB) : null,
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_filterLabels[m]!,
                            style: TextStyle(
                                fontSize: 14,
                                color: m == _filter
                                    ? const Color(0xFF1F4FC4)
                                    : ink)),
                        if (m == _filter) svg(checkSvg, 16),
                      ],
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );

  /// The round state button at each end of the row: outlined icon when off,
  /// solid colored with a white check when on.
  Widget _flag(bool on, Color onColor, String offIcon, VoidCallback onTap,
          String key) =>
      GestureDetector(
        key: Key(key),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? onColor : const Color(0xFFFAFCFF),
            shape: BoxShape.circle,
            border: on ? null : Border.all(color: const Color(0xFFD6E0EF)),
          ),
          child: on ? svg(checkWhiteSvg, 18) : svg(offIcon, 19),
        ),
      );

  Widget _dot() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7),
        child: Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
              color: muted.withValues(alpha: .5), shape: BoxShape.circle),
        ),
      );

  Widget _pinRow(Customer c) {
    if (c.pin.isEmpty) {
      return const Text('بدون رقم سري',
          style: TextStyle(fontSize: 12.5, color: muted, height: 1.2));
    }
    final k = c.id ?? c.createdAt;
    final visible = _visiblePins.contains(k);
    return Flexible(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(visible ? c.pin : '••••',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12.5, color: muted, height: 1.2)),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          key: Key('eye-$k'),
          onTap: () => _togglePinVisible(c),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: svg(visible ? eyeOffSvg : eyeSvg, 15),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          key: Key('copy-$k'),
          onTap: () => _copyPin(c),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: svg(copySvg, 15),
          ),
        ),
      ]),
    );
  }

  Widget _card(_Entry e) {
    final c = e.customer;
    final k = c.id ?? c.createdAt;
    return Padding(
      key: ValueKey('row-$k'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GestureDetector(
        onLongPress: () => _edit(e),
        child: Glass(
          height: 72,
          radius: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            // Rightmost in RTL: the card-received flag.
            _flag(c.cardReceived, _green, cardSvg, () => _toggle(e, card: true),
                'card-$k'),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15.5, color: ink, height: 1.2)),
                  const SizedBox(height: 4),
                  Row(children: [
                    svg(usersSvg, 13),
                    const SizedBox(width: 4),
                    Text('${c.familySize}',
                        style: const TextStyle(
                            fontSize: 12.5, color: muted, height: 1.2)),
                    _dot(),
                    _pinRow(c),
                  ]),
                ],
              ),
            ),
            const SizedBox(width: 6),
            // Leftmost in RTL: the goods-delivered flag.
            _flag(c.goodsDelivered, blue, boxSvg,
                () => _toggle(e, card: false), 'goods-$k'),
          ]),
        ),
      ),
    );
  }
}
