import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/customer.dart';
import '../data/customer_db.dart';
import 'delete_dialog.dart';
import 'icons.dart';
import 'style.dart';

/// What the edit sheet hands back to the page.
class EditOutcome {
  final Customer customer;
  final bool deleted;
  const EditOutcome.saved(this.customer) : deleted = false;
  const EditOutcome.deleted(this.customer) : deleted = true;
}

/// Centered card. Returns the saved customer.
Future<Customer?> showAddCustomerDialog(BuildContext context) =>
    showGeneralDialog<Customer>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x473A2F26),
      transitionDuration: const Duration(milliseconds: 180),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: Tween(begin: .96, end: 1.0).animate(a), child: child),
      ),
      pageBuilder: (_, __, ___) => const _CustomerForm(),
    );

/// Same card, prefilled, with a delete button.
Future<EditOutcome?> showEditCustomerDialog(
        BuildContext context, Customer customer) =>
    showGeneralDialog<EditOutcome>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x473A2F26),
      transitionDuration: const Duration(milliseconds: 180),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: Tween(begin: .96, end: 1.0).animate(a), child: child),
      ),
      pageBuilder: (_, __, ___) => _CustomerForm(existing: customer),
    );

class _CustomerForm extends StatefulWidget {
  final Customer? existing;
  const _CustomerForm({this.existing});

  @override
  State<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<_CustomerForm> {
  late final TextEditingController _name;
  late final TextEditingController _family;
  late final TextEditingController _pin;
  bool _busy = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _family =
        TextEditingController(text: e == null ? '' : e.familySize.toString());
    _pin = TextEditingController(text: e?.pin ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _family.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 14)),
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final fam = int.tryParse(_family.text.trim()) ?? 0;
    final pin = _pin.text.trim();
    if (_busy) return;
    if (name.isEmpty || fam < 1) {
      _toast('اكتب اسم العميل وعدد أفراد الأسرة');
      return;
    }
    if (pin.length != 4) {
      _toast('الرقم السري لازم يكون 4 أرقام');
      return;
    }
    _busy = true;
    final old = widget.existing;
    var saved = old == null
        ? Customer(
            name: name,
            familySize: fam,
            pin: pin,
            createdAt: DateTime.now().millisecondsSinceEpoch,
          )
        : old.copyWith(name: name, familySize: fam, pin: pin);
    try {
      if (old == null) {
        final id = await CustomerDb.instance.insert(saved);
        saved = Customer(
          id: id,
          name: saved.name,
          familySize: saved.familySize,
          pin: saved.pin,
          createdAt: saved.createdAt,
        );
      } else {
        await CustomerDb.instance.update(saved);
      }
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, old == null ? saved : EditOutcome.saved(saved));
  }

  Future<void> _delete() async {
    final old = widget.existing;
    if (old == null) return;
    final ok = await showDeleteDialog(context, old.name);
    if (ok != true || !mounted) return;
    try {
      if (old.id != null) await CustomerDb.instance.delete(old.id!);
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, EditOutcome.deleted(old));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      type: MaterialType.transparency,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Padding(
            padding: EdgeInsets.fromLTRB(30, 20, 30, 20 + bottom),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: line),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(
                    child: Text(_isEdit ? 'تعديل العميل' : 'عميل جديد',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, color: ink)),
                  ),
                  if (_isEdit)
                    GestureDetector(
                      key: const Key('deleteButton'),
                      onTap: _delete,
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                            color: Color(0xFFFBE9E7), shape: BoxShape.circle),
                        child: svg(trashSvg, 20),
                      ),
                    ),
                ]),
                const SizedBox(height: 16),
                _field(_name, 'اسم العميل', TextInputType.name,
                    key: 'nameField'),
                const SizedBox(height: 10),
                _field(_family, 'عدد أفراد الأسرة', TextInputType.number,
                    digits: true, key: 'familyField'),
                const SizedBox(height: 10),
                _field(_pin, 'الرقم السري للبطاقة (4 أرقام)',
                    TextInputType.number,
                    digits: true, maxLen: 4, key: 'pinField'),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      key: const Key('saveButton'),
                      onTap: _save,
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: navy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('حفظ',
                            style:
                                TextStyle(fontSize: 15.5, color: Colors.white)),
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
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, TextInputType type,
          {bool digits = false, int? maxLen, String? key}) =>
      Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFCFBF9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: line),
        ),
        child: Center(
          child: TextField(
            key: key == null ? null : Key(key),
            controller: c,
            keyboardType: type,
            inputFormatters: [
              if (digits) FilteringTextInputFormatter.digitsOnly,
              if (maxLen != null) LengthLimitingTextInputFormatter(maxLen),
            ],
            style: const TextStyle(fontSize: 15, color: ink),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13.5, color: muted),
              border: InputBorder.none,
              isCollapsed: true,
            ),
          ),
        ),
      );
}
