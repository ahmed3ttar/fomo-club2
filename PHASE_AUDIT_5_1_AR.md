# مراجعة ترابط المراحل — FOMO Club 5.1

> هذا تدقيق تاريخي لنسخة 5.1. تدقيق النسخة الحالية موجود في
> `PHASE_AUDIT_6_0_AR.md`، وهو المرجع المعتمد لأي اختلاف في الصوت أو الأتمتة
> أو النشر.

## النتيجة

النسخة 5.1 Patch فوق 5.0 داخل نفس المشروع. لم تُنشأ نسخة Auth أو Catalog أو
Inventory أو Orders أو Firebase منفصلة. التغييرات محصورة في العربية، الخط،
اكتشاف الـFunny Presets، الساوندات، وتحديث Poll الموجود إلى القالب العربي.

| المرحلة | دليل بقائها متصلة | الحالة في المصدر |
| --- | --- | --- |
| 1.4 Auth/Roles | نفس `AuthGate` و`users/{uid}` والأدوار | موجود |
| 2.x Fuel/Orders | نفس Catalog وItem Detail و`orders` | موجود |
| 3.x Hospitality/Stock | نفس Guest Sessions والمخزون الخاص | موجود |
| 4.0 Outside Run | نفس `group_runs/participants` والتسوية بالقروش | موجود |
| 5.0 Culture Lab | نفس Collections والTransactions والRules | موجود |
| 5.1 Arabic/Sounds | Cairo + RTL + Arabic copy + 7 cues + visible presets | مضاف |

## تدقيق عدم كسر القيود

- لم تتغير wire names للـPresets أو Protocols أو Status؛ المستندات القديمة
  تُقرأ كما هي وتُعرض بعناوين عربية.
- لم تتغير Security Rules لمسارات Boost/Roulette/Wishlist/Poll/Recap.
- تحديث Poll الإنجليزي ينفذه Admin داخل Transaction ويغيّر `question` و
  `option_labels` فقط؛ Subcollection الأصوات لا تُحذف.
- `ClubAudio` يمسك الأخطاء ولا يدخل داخل Firestore Transaction، لذلك الصوت لا
  يستطيع تحويل كتابة ناجحة إلى فاشلة.
- زر الكتم Session-only ولا يكتب Preference أو Tracking في Firebase.
- ملفات Cairo تشمل العربية واللاتينية، وأوزان 400/500/600/700/800/900 مسجلة في
  `pubspec.yaml` مع رخصة OFL داخل `assets/fonts/`.
- لا يوجد Sound أو Culture route داخل Guest Sessions.

## التحقق المتاح داخل بيئة التسليم

- تم فحص 32 ملف Dart مقارنة مباشرة بحزمة 5.0 بنفس Parser؛ لا توجد أي زيادة في
  أخطاء التحليل، وانخفض العدد في شاشة Culture Lab بمقدار واحد.
- تم التحقق من 88 Import نسبيًا، ومراجع Assets الظاهرة في المصدر، وملفات
  YAML/JSON؛ لا يوجد مسار مفقود.
- تم فحص 7 ملفات WAV: PCM 16-bit، Mono، 44.1 kHz، ومدد من 0.34 إلى 1.72 ثانية.
- تم فحص 6 ملفات Cairo؛ كل وزن مستخدم يحتوي Glyphs العربية واللاتينية المطلوبة.
- شاشة Culture Lab تحتوي أكثر من 3,100 حرف عربي فعلي، بالإضافة إلى `RTL`،
  وليست مجرد عنوان عربي منفرد.
- `firestore.rules` مطابق byte-for-byte لحزمة 5.0؛ SHA-256 هو
  `f6aad23b3797632ed87c4bd72daefeb33414701308817d6ada6204dce8adee83`.
- Runtime النهائي يحتاج Flutter SDK وجهازًا أو Chrome، وهي غير متاحة في بيئة
  التجهيز الحالية.

## بوابات Production المتبقية

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. نشر Firestore Rules/Indexes.
5. تجربة Employee وAdmin وGuest على موبايل صغير وChrome Wide.
6. سماع الساوندات على Android/iOS والتحقق من زر الكتم ومستوى الصوت.
