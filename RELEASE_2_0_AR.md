# FOMO Club 2.0 — Fuel Station

هذه نسخة إقفال المرحلة الثانية فوق نفس مشروع Flutter/Firebase ونسخة الدخول
`1.4`، وليست تطبيقًا منفصلًا.

## تجربة الموظف

- Home جديد به Mood Ordering: `Need Focus` و`Exhausted` و`Chilling`.
- منيو حي من Firestore مع Search وFilters للأقسام والمود.
- 15 صنفًا بصور Product أصلية محلية، منها ثلاث Signature Drinks:
  `Purple Rush` و`Golden Hour` و`Deadline Defender`.
- تخصيص Size وSugar وMilk وTemperature وQuantity وPantry Note.
- Mission Bag/Cart قبل الإرسال.
- طلب Standard أو Morning Schedule مع تأكيد الحضور.
- Emergency Override بالضغط المطوّل، مع سبب إجباري وCooldown مدته 30 دقيقة.
- Live Tracking وCancel أثناء `pending`.
- My Usual وHistory وReorder بنفس التخصيصات.
- أزرار Send a Boost وOutside Run موجودة في Home، لكنها تعرض الإصدار الصحيح
  القادم بدل فتح شاشة وهمية.

## تجربة الـPantry والـAdmin

- Production Queue متعددة الأصناف، تعرض كل التخصيصات والملاحظات والمود والمكتب.
- ترتيب ثابت: VIP Gold ثم Emergency ثم Scheduled ثم Standard.
- Ingredient Control: إيقاف مكوّن يعطّل كل الأصناف المعتمدة عليه فورًا.
- Catalog حي؛ الـAdmin فقط يستطيع Pause/Restore للأصناف.
- أول Admin نشط يزرع `catalog` و`ingredients` تلقائيًا إذا كانا فارغين.
- Team & Roles ما زالت تعمل كما في النسخة السابقة.

## نشر Firebase المطلوب

قبل تجربة الطلبات الجديدة انشر القواعد والفهارس المرفقة:

```powershell
firebase deploy --project fomo-pantry --only firestore:rules,firestore:indexes
```

ثم شغّل التطبيق وسجّل بحساب Admin مرة واحدة. سيظهر المنيو تلقائيًا. إذا كانت
قاعدة البيانات فارغة ولم يظهر، افتح `Command Center → Catalog → RESTORE`.

## التشغيل

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

رقم النسخة: `2.0.0+6`.

## ملاحظة الأمان

قواعد Firestore تمنع الموظف من إنشاء VIP، وتتحقق من ملكية الطلب والـstatus
والـpriority والجدولة وسبب الـEmergency. الـCooldown الحالي UX guard داخل
التطبيق؛ عند مرحلة Release Polish سننقله إلى Backend trusted enforcement حتى لا
يمكن تجاوزه من Client معدل.

## ما بعد هذه النسخة

المرحلة التالية حسب الخريطة هي `Hospitality & VIP 3.0`. بقية الأفكار محفوظة في
`ROADMAP_AR.md` في إصداراتها، ولم تُحشر داخل Fuel Station كتجارب ناقصة.
