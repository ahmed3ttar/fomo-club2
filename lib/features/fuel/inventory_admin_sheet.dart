import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import 'fuel_models.dart';

class InventoryAdminSheet extends StatefulWidget {
  const InventoryAdminSheet({super.key, this.initial});

  final IngredientStock? initial;

  static Future<IngredientStock?> show(
    BuildContext context, {
    IngredientStock? initial,
  }) {
    return showModalBottomSheet<IngredientStock>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InventoryAdminSheet(initial: initial),
    );
  }

  @override
  State<InventoryAdminSheet> createState() => _InventoryAdminSheetState();
}

class _InventoryAdminSheetState extends State<InventoryAdminSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _id;
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  late final TextEditingController _reorder;
  late final TextEditingController _category;
  late final TextEditingController _sortOrder;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final value = widget.initial;
    _id = TextEditingController(text: value?.id ?? '');
    _name = TextEditingController(text: value?.name ?? '');
    _quantity = TextEditingController(
      text: value == null ? '' : '${value.quantity}',
    );
    _unit = TextEditingController(text: value?.unit ?? 'عبوة');
    _reorder = TextEditingController(
      text: value == null ? '' : '${value.reorderLevel}',
    );
    _category = TextEditingController(text: value?.category ?? 'مشروبات');
    _sortOrder = TextEditingController(
      text: value == null ? '900' : '${value.sortOrder}',
    );
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    _quantity.dispose();
    _unit.dispose();
    _reorder.dispose();
    _category.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final quantity = double.parse(_quantity.text.trim());
    Navigator.of(context).pop(
      IngredientStock(
        id: _id.text.trim().toLowerCase(),
        name: _name.text.trim(),
        isAvailable: quantity > 0,
        sortOrder: int.parse(_sortOrder.text.trim()),
        quantity: quantity,
        unit: _unit.text.trim(),
        reorderLevel: double.parse(_reorder.text.trim()),
        category: _category.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 680),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 46,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionLabel(
                  _editing ? 'تعديل المخزون' : 'مكوّن جديد',
                  color: AppColors.blue,
                ),
                const SizedBox(height: 5),
                BidiText(
                  _editing
                      ? 'غيّر الاسم أو الوحدة أو حد التنبيه من غير ما تفتح الكود.'
                      : 'سجّل أي مشروب أو خامة جديدة، وهتظهر فورًا في اختيار مكوّنات المنيو.',
                  style: const TextStyle(color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _id,
                  enabled: !_editing,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'كود المكوّن (إنجليزي من غير مسافات)',
                    hintText: 'mango_juice',
                    prefixIcon: Icon(Icons.tag_rounded),
                  ),
                  validator: (value) {
                    final id = value?.trim() ?? '';
                    if (!RegExp(r'^[a-z0-9_]{2,48}$').hasMatch(id)) {
                      return 'استخدم حروف إنجليزي صغيرة وأرقام و _ بس';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'الاسم اللي هيظهر للأدمن',
                    prefixIcon: Icon(Icons.inventory_2_rounded),
                  ),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 2 ? 'اكتب اسم واضح' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'الكمية الحالية',
                        ),
                        validator: _nonNegativeNumber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _unit,
                        decoration: const InputDecoration(
                          labelText: 'الوحدة',
                          hintText: 'علبة / زجاجة / كيلو',
                        ),
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'اكتب الوحدة'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _reorder,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'نبّهني عند',
                        ),
                        validator: _nonNegativeNumber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _sortOrder,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'ترتيب الظهور',
                        ),
                        validator: (value) =>
                            int.tryParse(value?.trim() ?? '') == null
                            ? 'اكتب رقم صحيح'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _category,
                  decoration: const InputDecoration(
                    labelText: 'قسم المخزون',
                    hintText: 'تلاجة / قهوة / سناكس',
                    prefixIcon: Icon(Icons.category_rounded),
                  ),
                  validator: (value) =>
                      (value?.trim().isEmpty ?? true) ? 'اكتب القسم' : null,
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save_rounded),
                    label: BidiText(
                      _editing ? 'احفظ التعديل' : 'ضيفه للمخزون',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _nonNegativeNumber(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || number < 0 ? 'اكتب رقم صفر أو أكبر' : null;
  }
}
