# FOMO Club 4.0 — Outside Run

هذه النسخة تكمل نفس تطبيق ومستودع ومشروع Firebase الخاصين بالمراحل السابقة.
رقمها `4.0.0+11`، ولا تغيّر Bundle IDs أو إعدادات الاتصال الحالية.

## ما تم تنفيذه

- مدخل `Outside Run` حي من Employee Home، ومدخل سريع من رأس Command Center
  للـPantry وAdmin.
- شاشة Responsive فيها Live وHistory، وحالات Loading وEmpty وPermission/Error.
- إنشاء جولة باسم المطعم وموعد إغلاق بعد 15 أو 30 أو 45 أو 60 دقيقة.
- كل عضو يضيف طلبه، Food Subtotal وطريقة `Cash` أو `InstaPay`، ويستطيع تعديل
  طلبه أو حذفه فقط قبل انتهاء المؤقت.
- المنظم أو Admin يضيف Delivery وTax وDiscount وOther Fees، ويمكنه تعديلها حتى
  لحظة قفل الفاتورة حتى لو انتهى وقت انضمام الأعضاء.
- القفل يكتب حصة كل عضو والإجمالي المقفول في Firestore Transaction واحدة.
- بعد القفل تظهر تفاصيل Food/Delivery/Tax/Fees/Discount لكل شخص، مع Paid/Not
  Paid وملخص كامل قابل للنسخ.
- عند اكتمال كل المدفوعات تتحول الجولة تلقائيًا إلى `settled` وتنتقل إلى History.
- حد أقصى 50 مشاركًا حتى تظل عملية القفل صغيرة وواضحة.

## قاعدة الحساب الدقيقة

كل مبلغ يُقرأ ويُحفظ كـInteger Piasters؛ `250.75 EGP` تصبح `25075` مباشرة من
النص من غير المرور على Floating-point. أي كسر أصغر من قرش يُرفض بدل تقريبه.

1. Delivery وTax وOther Fees تتوزع بنسبة Food Subtotal لكل عضو.
2. يُحسب Gross لكل عضو بعد الرسوم.
3. Discount يتوزع بنسبة Gross حتى لا تصبح حصة فرد سالبة.
4. كل قسمة تبدأ بالجزء الصحيح، ثم تذهب القروش المتبقية إلى أعلى Mathematical
   Remainder، وعند التعادل يحسم الترتيب الثابت للـUID.
5. يُرفض القفل إذا كان الخصم أكبر من كامل الفاتورة، أو لم يوجد مشارك، أو فقدت
   وثيقة مشارك أثناء العملية.

النتيجة الحتمية هي:

```text
sum(person.total_minor)
= sum(food subtotals) + delivery + tax + other fees - discount
```

## نموذج Firestore

```text
group_runs/{runId}
├── restaurant_name, organizer_id, closes_at, status
├── participant_ids, participant_count, paid_count
├── delivery_fee_minor, tax_minor, discount_minor, other_fees_minor
├── settled_subtotal_minor, settled_total_minor, settlement_version
└── participants/{uid}
    ├── user_id, user_name, order_summary, subtotal_minor
    ├── payment_method, is_paid, paid_at
    └── delivery_share_minor, tax_share_minor,
        discount_share_minor, other_fees_share_minor, total_minor
```

لا يوجد Composite Index جديد في 4.0؛ استعلاما الجولات والمشاركين يعتمدان على
ترتيب Single-field بـ`created_at`، وهو مفهرس تلقائيًا في Firestore.

## الصلاحيات والحماية

- القراءة لأي حساب مسجل ونشط فقط.
- إنشاء الجولة لأي حساب نشط، ويُثبّت Auth UID كمنظم.
- العضو يكتب وثيقته هو فقط قبل الموعد، ولا يستطيع تغيير حقول التسوية أو الدفع
  أثناء مرحلة الطلب.
- إضافة/حذف UID من قائمة الجولة مرتبطة بإنشاء/حذف وثيقة المشارك باستخدام
  `existsAfter()` و`getAfter()`؛ أي نصف عملية يُرفض.
- Shared Costs والقفل والإلغاء للمنظم أو Admin فقط.
- Paid/Not Paid للعضو نفسه أو المنظم أو Admin، مع ربط عداد الجولة ووثيقة العضو
  في نفس Transaction.
- Field allowlists، أنواع المبالغ، الحد الأقصى للمبالغ وحالات الانتقال محمية
  في `firestore.rules`.

## أول تشغيل بعد الترقية

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:rules,firestore:indexes
flutter run -d chrome
```

لا يحتاج Outside Run إلى Seed. تحديث الملف المحلي وحده لا ينشر القواعد على
مشروع Firebase.

## سيناريو قبول كامل

1. افتح التطبيق بحسابي Employee نشطين، A وB.
2. ينشئ A جولة لمدة 15 دقيقة.
3. يضيف A طلبًا بـ`200.00` وB طلبًا بـ`100.00` ويختار كل منهما طريقة الدفع.
4. يضيف A: Delivery `30.00`، Tax `15.00`، Discount `15.00`.
5. اقفل الفاتورة؛ المتوقع A=`220.00` وB=`110.00` والإجمالي=`330.00`.
6. تأكد أن أي تعديل للطلبات بعد القفل مرفوض.
7. علّم A ثم B كـPaid؛ بعد B تصبح الجولة Everyone Paid وتظهر في History.
8. جرّب Employee غير مشارك: يقرأ الجولة لكنه لا يعدّل طلب شخص آخر أو الرسوم.
9. جرّب Pantry/Admin من Command Center، وتأكد من فتح نفس البيانات من المدخل
   السريع وعدم وجود تطبيق أو Collection موازية.
10. اختبر إلغاء جولة مفتوحة، وانتهاء المؤقت، وفقد الشبكة أثناء حفظ أو قفل؛ يجب
    أن تظهر رسالة خطأ من غير نصف تسوية.

## حالة التحقق

تمت مراجعة بنية Dart لكل ملفات `lib/` و`test/`، تنسيق ملفات 4.0، مطابقة مراجع
الأصول، قواعد الحساب، JSON/YAML وبنية Security Rules داخل بيئة الحزمة. هذه
البيئة لا تحتوي Flutter/Dart SDK ولا جلسة Firebase مصرحًا بها، لذلك تبقى أوامر
`flutter analyze` و`flutter test` ونشر القواعد وتجربة الحسابين أعلاه بوابة
الإقفال على جهاز المشروع. التفاصيل في `PHASE_AUDIT_4_0_AR.md`.

## مراجع رسمية

- https://firebase.google.com/docs/firestore/manage-data/transactions
- https://firebase.google.com/docs/firestore/security/rules-conditions
- https://firebase.google.com/docs/firestore/security/get-started
- https://docs.flutter.dev/ui/adaptive-responsive/safearea-mediaquery
