import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import 'fuel_models.dart';

class CatalogAdminSheet extends StatefulWidget {
  const CatalogAdminSheet({super.key, required this.ingredients, this.initial});

  final List<IngredientStock> ingredients;
  final FuelCatalogItem? initial;

  static Future<FuelCatalogItem?> show(
    BuildContext context, {
    required List<IngredientStock> ingredients,
    FuelCatalogItem? initial,
  }) {
    return showModalBottomSheet<FuelCatalogItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          CatalogAdminSheet(ingredients: ingredients, initial: initial),
    );
  }

  @override
  State<CatalogAdminSheet> createState() => _CatalogAdminSheetState();
}

class _CatalogAdminSheetState extends State<CatalogAdminSheet> {
  static const _imageChoices = <String>[
    'assets/images/fuel/espresso.webp',
    'assets/images/fuel/cappuccino.webp',
    'assets/images/fuel/iced_coffee.webp',
    'assets/images/fuel/iced_latte.webp',
    'assets/images/fuel/lemon_mint.webp',
    'assets/images/fuel/still_water.webp',
    'assets/images/fuel/sparkling_water.webp',
    'assets/images/fuel/chocolate_biscuits.webp',
    'assets/images/fuel/snack_duo.webp',
    'assets/images/fuel/deadline_defender.webp',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _id;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _image;
  late final TextEditingController _sortOrder;
  late final TextEditingController _sizes;
  late final TextEditingController _variants;
  late final TextEditingController _sugars;
  late final TextEditingController _milks;
  late final TextEditingController _temperatures;
  late FuelCategory _category;
  late Set<String> _ingredients;
  late Set<FuelMood> _moods;
  late bool _active;
  late bool _signature;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    _id = TextEditingController(text: item?.id ?? '');
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _image = TextEditingController(
      text: item?.imageAsset ?? _imageChoices.first,
    );
    _sortOrder = TextEditingController(
      text: item == null ? '900' : '${item.sortOrder}',
    );
    _sizes = TextEditingController(text: item?.sizes.join(', ') ?? '');
    _variants = TextEditingController(text: item?.variants.join(', ') ?? '');
    _sugars = TextEditingController(text: item?.sugars.join(', ') ?? '');
    _milks = TextEditingController(text: item?.milks.join(', ') ?? '');
    _temperatures = TextEditingController(
      text: item?.temperatures.join(', ') ?? '',
    );
    _category = item?.category ?? FuelCategory.cold;
    _ingredients = {...?item?.ingredientIds};
    _moods = {...?item?.moods};
    _active = item?.isActive ?? true;
    _signature = item?.isSignature ?? false;
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    _description.dispose();
    _image.dispose();
    _sortOrder.dispose();
    _sizes.dispose();
    _variants.dispose();
    _sugars.dispose();
    _milks.dispose();
    _temperatures.dispose();
    super.dispose();
  }

  List<String> _list(TextEditingController controller) => controller.text
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .take(20)
      .toList(growable: false);

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_ingredients.isEmpty) {
      showActionMessage(
        context,
        'اختار مكوّن واحد على الأقل عشان الصنف يقف تلقائي لو المخزون خلص.',
        error: true,
      );
      return;
    }
    Navigator.of(context).pop(
      FuelCatalogItem(
        id: _id.text.trim().toLowerCase(),
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category,
        imageAsset: _image.text.trim(),
        sortOrder: int.parse(_sortOrder.text.trim()),
        ingredientIds: _ingredients.toList(growable: false),
        sizes: _list(_sizes),
        variants: _list(_variants),
        sugars: _list(_sugars),
        milks: _list(_milks),
        temperatures: _list(_temperatures),
        moods: _moods.toList(growable: false),
        isActive: _active,
        inventoryAvailable: widget.initial?.inventoryAvailable ?? true,
        isSignature: _signature,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 760),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.92,
          minChildSize: 0.70,
          maxChildSize: 0.96,
          builder: (context, controller) => Form(
            key: _formKey,
            child: ListView(
              controller: controller,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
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
                  _editing ? 'عدّل الصنف' : 'نزّل صنف جديد',
                  color: AppColors.magenta,
                ),
                const SizedBox(height: 5),
                const BidiText(
                  'كل اللي هتكتبه هنا هينزل على المنيو فورًا، من غير تعديل كود.',
                  style: TextStyle(color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _id,
                        enabled: !_editing,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'كود الصنف',
                          hintText: 'mango_smoothie',
                        ),
                        validator: (value) {
                          final id = value?.trim() ?? '';
                          if (!RegExp(r'^[a-z0-9_]{2,48}$').hasMatch(id)) {
                            return 'حروف إنجليزي صغيرة وأرقام و _ بس';
                          }
                          return null;
                        },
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
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'اسم الصنف على المنيو',
                    prefixIcon: Icon(Icons.local_cafe_rounded),
                  ),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 2 ? 'اكتب اسم واضح' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLength: 220,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'وصف روش قصير',
                    hintText: 'مثال: ينقذك قبل الـMeeting من غير وعود كدابة.',
                    counterText: '',
                  ),
                  validator: (value) =>
                      (value?.trim().isEmpty ?? true) ? 'اكتب وصف صغير' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<FuelCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'قسم المنيو'),
                  items: [
                    for (final category in FuelCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: BidiText(category.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 18),
                const SectionLabel('صورة الصنف', color: AppColors.blue),
                const SizedBox(height: 9),
                SizedBox(
                  height: 78,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _imageChoices.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final value = _imageChoices[index];
                      final selected = _image.text == value;
                      return GestureDetector(
                        onTap: () => setState(() => _image.text = value),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 78,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected ? AppColors.blue : Colors.white12,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(value, fit: BoxFit.cover),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _image,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'أو حط لينك صورة HTTPS',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                  validator: (value) {
                    final image = value?.trim() ?? '';
                    if (image.startsWith('assets/')) return null;
                    final uri = Uri.tryParse(image);
                    if (uri == null ||
                        uri.scheme != 'https' ||
                        uri.host.isEmpty) {
                      return 'اختار صورة فوق أو حط لينك HTTPS صحيح';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                const SectionLabel('مكوّنات الصنف', color: AppColors.gold),
                const SizedBox(height: 7),
                const BidiText(
                  'لما أي مكوّن مختار يخلص، الصنف هيختفي تلقائي من الطلب.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                const SizedBox(height: 10),
                if (widget.ingredients.isEmpty)
                  const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'المخزون فاضي',
                    message: 'ضيف المكوّنات من تبويب المخزون الأول.',
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final ingredient in widget.ingredients)
                        FilterChip(
                          label: BidiText(ingredient.name),
                          selected: _ingredients.contains(ingredient.id),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _ingredients.add(ingredient.id);
                            } else {
                              _ingredients.remove(ingredient.id);
                            }
                          }),
                        ),
                    ],
                  ),
                const SizedBox(height: 20),
                const SectionLabel('الاختيارات', color: AppColors.blue),
                const SizedBox(height: 8),
                _CommaField(
                  controller: _sizes,
                  label: 'الأحجام',
                  hint: 'Regular, Large',
                ),
                const SizedBox(height: 10),
                _CommaField(
                  controller: _variants,
                  label: 'الأنواع',
                  hint: 'Mango, Strawberry',
                ),
                const SizedBox(height: 10),
                _CommaField(
                  controller: _sugars,
                  label: 'السكر',
                  hint: 'من غير, خفيف, مظبوط, زيادة',
                ),
                const SizedBox(height: 10),
                _CommaField(
                  controller: _milks,
                  label: 'اللبن',
                  hint: 'كامل, خالي الدسم, Oat',
                ),
                const SizedBox(height: 10),
                _CommaField(
                  controller: _temperatures,
                  label: 'الحرارة',
                  hint: 'سخن, ساقع, تلج خفيف',
                ),
                const SizedBox(height: 18),
                const SectionLabel('يناسب مود إيه؟', color: AppColors.magenta),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mood in FuelMood.values)
                      FilterChip(
                        avatar: Icon(mood.icon, size: 16),
                        label: BidiText(mood.label),
                        selected: _moods.contains(mood),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _moods.add(mood);
                          } else {
                            _moods.remove(mood);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _signature,
                  onChanged: (value) => setState(() => _signature = value),
                  title: const BidiText('خلطة FOMO مميزة'),
                  subtitle: const BidiText('تظهر بعلامة Special على الكارت'),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                  title: const BidiText('نزّله على المنيو فورًا'),
                  subtitle: const BidiText(
                    'تقدر توقفه في أي وقت من غير ما تمسحه',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                    ),
                    icon: const Icon(Icons.rocket_launch_rounded),
                    label: BidiText(
                      _editing ? 'احفظ التعديل' : 'نزّل الصنف على المنيو',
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
}

class _CommaField extends StatelessWidget {
  const _CommaField({
    required this.controller,
    required this.label,
    required this.hint,
  });

  final TextEditingController controller;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: 'افصل كل اختيار بفاصلة',
      ),
    );
  }
}
