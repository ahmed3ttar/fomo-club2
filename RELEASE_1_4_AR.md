# FOMO Club 1.4 — After-hours Member Pass

هذه هي نسخة إقفال مرحلة **Login & Foundation** بصريًا ووظيفيًا.

## ما تغيّر

- استخدمنا المرجع المرسل في شكل الكارت والحقول فقط: Labels فوق الحقول،
  Outlined boxes كبيرة، زوايا ناعمة، وGlass depth واضح.
- التصميم منفّذ كـFlutter widgets حقيقية، وليس صورة ثابتة أو Form مرسوم داخل
  الخلفية؛ لذلك الكتابة والتحقق وForgot Password والـAutofill تعمل طبيعيًا.
- الخلفية أصبحت عالم FOMO Club بعد ساعات العمل: Lounge كريتيف، Coffee/Fuel
  bar، شاشات حملات، إضاءة Magenta وCobalt ولمسات Gold.
- توجد خلفية Portrait للموبايل وخلفية Wide للويب والكمبيوتر، ويختار التطبيق
  الأصل الأنسب تلقائيًا حسب أبعاد الشاشة.
- الهوية داخل الكارت أصبحت Guest-list Member Pass، مع Agency quips متغيّرة.
- صوت الدخول الحالي محفوظ كما هو، بدون زر تحكم.

## رقم النسخة

`1.4.0+5`

## التشغيل بعد فك الضغط

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

الخطوة التالية بعد اعتماد هذه النسخة هي **Fuel Station 2.0** لتطوير المنيو
والتخصيص والسلة وMy Usual وإعادة تصميم شاشات Employee وPantry من الداخل.
