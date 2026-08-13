# مراجعة إقفال المراحل — حتى FOMO Club 5.0

> ملف أرشيفي يصف صلاحيات 5.0 وقتها. قواعد وأتمتة 6.0 هي المعتمدة الآن؛ راجع
> `PHASE_AUDIT_6_0_AR.md` لأي اختلاف في النشر أو المزامنة.

هذا التقرير يراجع أن Culture Lab 5.0 أضيفت فوق نفس الأساس من غير كسر أو تكرار
متطلبات 1.4–4.0. النتيجة تفصل بين **اكتمال التنفيذ في الحزمة** وبين اختبار
Production الذي يحتاج Flutter SDK ومشروع Firebase المنشور.

## نتيجة المراجعة

| المرحلة | دليل التنفيذ الموجود | النتيجة |
| --- | --- | --- |
| 1.4 Foundation | Firebase Auth، إنشاء profile غير نشط، AuthGate، الأدوار، reset وSonic Logo | مكتمل في الكود |
| 2.0 Fuel Station | Catalog/Cart/Orders/Tracking/My Usual/History، الأولويات وPantry Queue | مكتمل في الكود |
| 2.1–2.2 Experience | Hero detail، glass dock، cinematic login، responsive assets وReduce Motion | مكتمل في الكود |
| 3.0 Hospitality | Guest Sessions، QR، Rooms، VIP/celebration lanes وPantry Guests | مكتمل في الكود |
| 3.1 Living/Stock | 30 صنفًا، 39 خامة، private quantities، safe availability، صور وصوت الخروج | مكتمل في الكود |
| 4.0 Outside Run | UI/Models/Repository، exact settlement، payments، Rules واختبارات Domain | مكتمل في الكود |
| 5.0 Culture Lab | Boost/Roulette/Wishlist/Poll/Recap/Personal check-in، UI/Repository/Rules/tests/docs | مكتمل في الكود |

## أدلة الربط وعدم الارتداد

- `lib/features/auth/auth_gate.dart` ما زال يوجّه الحساب نفسه إلى Employee أو
  Pantry/Admin؛ لم تُنشأ شاشة دخول أو قاعدة مستخدمين ثانية.
- `AppRole.fromWire` ما زال يحوّل `office_boy` و`officeboy` إلى Pantry، وقواعد
  Firestore تدعم القيم القديمة مؤقتًا.
- `FuelSeed` ما زال يثبت 30 Catalog Item و39 Ingredient/Consumable، واختبارات
  Domain تثبت العددين وتوافر صور Fuel المحلية.
- Employee لا يقرأ `ingredients`. Culture Lab يقرأ `catalog` الآمن فقط، ودليل
  `culture_members` لا ينسخ كمية مخزون أو دورًا أو إيميلًا.
- Hospitality ما زال يستخدم نفس `catalog` و`orders` وVIP/celebration lanes؛
  Culture Lab لا يظهر داخل Guest Session أو Guest QR.
- Outside Run يحتفظ بـ`group_runs/participants` وحساب Integer Piasters من دون
  تعديل نموذج التسوية أو إدخاله في Culture Lab.
- Choose For Me يستدعي `OrderRepository.placeOrder` الحالي. Boost Claim يكتب
  في `orders` الحالي، فتعمل Queue وHistory وCancellation من غير Feature موازية.
- Command Center يميّز Boost بعلامة فقط، ثم يستخدم نفس انتقالات الحالة
  والمسؤوليات الخاصة بالـPantry/Admin.
- Creative SOS وLatecomer Tax لا يغيران Priority Engine ولا يكتبان عقوبة.
- Personal check-in يستهلك `employeeOrdersProvider(uid)` فقط، بينما Weekly
  Recap يحفظ totals وعدد مشاركين لا أسماء أو استهلاك أشخاص.
- أرقام التطبيق وFirebase Options وAndroid/iOS bundle identifiers لم تتغير؛
  الترقية هي `5.0.0+12` داخل المشروع نفسه.

## بوابات التحقق المنفذة داخل بيئة الحزمة

- Parse لـ32 ملف Dart من دون Missing/Error nodes، مع فحص 87 استيرادًا نسبيًا
  و54 مرجع أصل محلي مقابل الملفات الفعلية.
- فحص التكرار في named arguments/formal parameters و811 field داخل 224 class،
  ومطابقة required named arguments في استدعاءات 168 constructor.
- مراجعة مسارات كل المراحل من الواجهة إلى Repository ثم Collection/Rules.
- فحص `firestore.rules` بقاعدة Firebase Security Rules الرسمية المبنية على
  grammar المنتج، مع مراجعة Field allowlists و`getAfter()` والحدود.
- فحص JSON لإعدادات Firebase/Web وYAML لـPubspec/Analysis Options، وكل package
  import موجود في dependencies المعلنة.
- 30 اختبار Domain مكتوبًا في ملف واحد، منها اختبارات Culture Lab مع استمرار
  اختبارات Auth/Fuel/Hospitality/Outside Run. كتابتها وفحص بنيتها لا يساوي
  ادعاء تشغيلها من دون Flutter SDK.
- مقارنة محتوى المصدر مع ZIP 4.0: الاختلافات محصورة في ملفات الربط المقصودة
  والـFeature/Docs/Rules/Tests الجديدة؛ بقية كود وأصول المراحل السابقة متطابقة.
- فحص الحزمة المضغوطة النهائي وفكها في مجلد مؤقت ثم إعادة فحوص البنية والقواعد
  على النسخة المفكوكة.

## مصفوفة الصلاحيات المتوقعة

| العملية | Employee | Pantry | Admin |
| --- | --- | --- | --- |
| قراءة الدليل/الأفكار/Poll/Roulette/Recap | نشط فقط | نشط فقط | نعم |
| إرسال/Claim/رفض Boost | طرف العملية فقط | طرف العملية فقط | طرف العملية أو قراءة إدارية |
| مزامنة كل `culture_members` | لا | لا | نعم |
| إنشاء Poll اليوم ونشر Weekly Recap | لا | لا | نعم |
| التصويت/الانضمام إلى Roulette | UID الشخص فقط | UID الشخص فقط | UID الشخص فقط |
| Spin Roulette | Host فقط | Host فقط | Host أو Admin |
| أرشفة فكرة | صاحبها | صاحبها | نعم |
| قراءة كميات `ingredients` | لا | نعم | نعم |

## بوابات Production المتبقية

بيئة إعداد الحزمة لا تحتوي Flutter/Dart SDK ولا تسجيل دخول Firebase. لذلك لا
يجوز الادعاء بأن النقاط التالية نُفذت هنا:

1. `flutter pub get && flutter analyze && flutter test` على جهاز المشروع.
2. نشر `firestore.rules` و`firestore.indexes.json` على مشروع `fomo-pantry` أو
   Emulator/Staging مطابق.
3. تشغيل سيناريو الصلاحيات الإيجابي والسلبي بثلاثة حسابات نشطة على الأقل.
4. Visual QA على موبايل صغير وChrome Wide مع Reduce Motion وفقد الشبكة.
5. فحص App Check/Crash reporting/Push/Remote Config والتوقيع والبناء النهائي؛
   هذه عناصر 6.0 وليست جزءًا مخفيًا من 5.0.

وجود هذه البوابات لا يعني أن Feature ناقصة في الكود؛ هو الفرق الضروري بين
Code-complete وبين ختم Production على بيئة لا تملكها حزمة المصدر.

## القرار التالي

بعد نجاح البوابات الخمس، المرحلة التالية هي `6.0 — Release Polish`: Push
Notifications، Remote Config/Feature Flags، Analytics يحترم الخصوصية، اختبارات
الأداء والانقطاع، Package IDs والتوقيع وAPK/AAB ونسخة iOS للنشر.
