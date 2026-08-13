# FOMO Club 3.0 — Hospitality & VIP

هذه النسخة تكمل مشروع `2.2` نفسه: تطبيق واحد، كود واحد وFirebase project واحد.
الإصدار يضيف رحلة الضيوف والاجتماعات وVIP، ويحتوي أيضًا على تعديل خلفية شاشة
الدخول الذي طلبه المستخدم بعد تجربة 2.2.

## تعديل شاشة الدخول

- عادت خلفيتا FOMO After-hours الأصليتان:
  - Portrait للموبايل.
  - Wide للويب والكمبيوتر.
- تختار الشاشة الصورة تلقائيًا حسب نسبة العرض إلى الارتفاع.
- أُلغي الـ`BackdropFilter` الذي كان يطمس الخلفية كاملة؛ الصورة نفسها تظل واضحة.
- بقيت حركة هادئة جدًا للصورة مع Magenta/Blue light wash خفيف.
- أصبح Blur الكارت الرئيسي `15` بدل `46`، وBlur حقول البيانات `10` بدل `18`.
- لم يتغير Firebase Login أو Reset أو الـControllers أو `AuthGate`.

## Hospitality Hub للموظف

- تبويب `HOST` خامس داخل Bottom Navigation الحالي.
- إنشاء Guest Session من شاشة Responsive تصلح للموبايل والـTablet.
- البيانات المطلوبة: اسم الضيف، اللغة، الغرفة، عدد الضيوف والحساسيات/النظام
  الغذائي.
- Guest Pass مؤقت بكود من 8 أحرف وQR قابل للمسح، مع انتهاء تلقائي بعد نافذة
  الزيارة وإمكانية نسخ الكود والرابط.
- Pre-arrival Order بموعد لا يقل عن 10 دقائق من وقت الإنشاء.
- VIP Gold Queue اختيارية وتظهر في نفس Production Queue الحالية.
- الباقات المتاحة:
  - Welcome Ritual.
  - Boardroom Premium.
  - Onboarding Package.
  - Pitch Win.
  - Deep Focus.
- كل باقة تستخدم عناصر الكتالوج وصور المنتجات والمخزون الحي الموجودين بالفعل.
- Refill يعيد باقة الجلسة من غير إنشاء Guest Session جديدة.
- Deep Focus يفعل `NO KNOCK` و`LEAVE QUIETLY` تلقائيًا، مع إمكانية التحكم
  اليدوي في التعليمات.
- Pitch Win يرسل Celebration Protocol إلى Lane منفصلة.

## Pantry / Admin

- تبويب `Guests` جديد داخل Command Center.
- إحصاءات للضيوف النشطين وVIP وDeep Focus والاحتفالات.
- Room Brief يعرض اللغة والغرفة وعدد الضيوف والمضيف والحساسيات وتعليمات الخدمة.
- Check-in وComplete للجلسة بتحولات حالة محددة.
- Celebration Lane مستقلة حتى لا تعطل Queue الطلبات اليومية.
- طلبات Hospitality العادية تظهر في Queue الأساسية بالترتيب الحالي:
  `VIP → Emergency → Scheduled → Standard`.

## Firestore

أضيفت مجموعة:

```text
guest_sessions/{sessionId}
rooms/{roomId}
```

وتظل طلبات الضيوف داخل:

```text
orders/{orderId}
```

مع `source = hospitality_app`. قواعد Firestore الجديدة تتحقق من ملكية المضيف،
الحساب النشط، صلاحية Pantry/Admin، قائمة الحقول المسموح بها، أحجام النصوص
والكميات، انتقالات الحالة، أولوية الطلب ووقت الـPre-arrival. لا تسمح القواعد
للضيف غير المسجل بقراءة Firestore؛ الـQR يعمل كتذكرة مؤقتة يعرضها الضيف أو
المضيف، وليس كوسيلة لتجاوز تسجيل الدخول.

عند دخول Admin لأول مرة، تُزرع قائمة الغرف الافتراضية إذا كانت `rooms` فارغة،
بينما يظل داخل التطبيق Fallback محلي حتى قبل الزرع.

## الاعتماد الجديد

```yaml
qr_flutter: ^4.1.0
```

استخدامه محصور في رسم QR محليًا داخل Flutter. لم تُضف أي Animation package،
وما زالت جميع الحركات مبنية بأدوات Flutter الأصلية.

## التشغيل والتحقق

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:rules,firestore:indexes
flutter run -d chrome
```

راجع السيناريوهات التالية:

1. Login على موبايل وعلى شاشة Wide والتأكد أن الخلفية واضحة والـblur داخل الكارت.
2. Guest Session فورية ثم مسح الـQR أو نسخ الكود.
3. Pre-arrival واختيار موعد صحيح ثم ظهوره في Queue.
4. Boardroom مع حساسية غذائية والتأكد من ظهورها للـPantry.
5. Deep Focus والتأكد من ظهور `NO KNOCK` و`LEAVE QUIETLY`.
6. Refill ثم Pitch Win والتأكد أن Celebration لا تظهر في Queue اليومية.
7. Pantry Check-in ثم Complete.
8. محاولة إنشاء أو تحديث غير مصرح به باستخدام Rules Emulator.

رقم النسخة: `3.0.0+9`.

بيئة التسليم الحالية لا تحتوي Flutter أو Dart SDK، لذلك فحص Runtime و
`flutter analyze/test` يحتاجان التنفيذ على جهاز Flutter قبل ختم الإصدار كنسخة
Production نهائية.
