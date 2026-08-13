# مراجعة إقفال المراحل — حتى FOMO Club 4.0

الغرض من هذا الملف هو التحقق من أن المرحلة 4.0 دخلت فوق نفس الأساس من غير أن
تُسقط متطلبات 1.4–3.1. المراجعة مبنية على الكود والأصول والقواعد الموجودة في
هذه الحزمة، مع فصل واضح بين اكتمال التنفيذ وبين اختبار Production الخارجي.

## نتيجة المراجعة

| المرحلة | دليل التنفيذ في الحزمة | النتيجة |
| --- | --- | --- |
| 1.4 Foundation | Firebase Auth، إنشاء profile غير نشط، AuthGate، Employee/Pantry/Admin، reset، Sonic Logo | مكتمل في الكود |
| 2.0 Fuel Station | Catalog/Cart/Orders/Tracking/My Usual/History، Priority Engine، Pantry Queue | مكتمل في الكود |
| 2.1–2.2 Experience | Hero detail، glass dock، cinematic login، responsive assets وReduce Motion | مكتمل في الكود |
| 3.0 Hospitality | Guest Sessions، QR، Rooms، protocols، VIP/celebration lanes، Pantry Guests | مكتمل في الكود |
| 3.1 Living/Stock | 30 صنفًا، 39 خامة، private quantities، safe catalog availability، 8 صور، logout sting | مكتمل في الكود |
| 4.0 Outside Run | UI + Models + Repository + exact settlement + Rules + tests + docs | مكتمل في الكود |

## نقاط عدم الارتداد

- `AppRole.fromWire` ما زال يحوّل `office_boy` و`officeboy` إلى Pantry، وقواعد
  Firestore تسمح لهما مؤقتًا في مسار الخدمة.
- Employee لا يشاهد `ingredients`: قواعد المجموعة للـPantry/Admin، بينما
  Availability العامة تصل من `catalog.inventory_available` فقط.
- Seed ما زال يحتوي 30 Catalog Item و39 Inventory Item، مع اختبارات تثبّت العدد.
- Hospitality ما زال يستخدم نفس Catalog وOrders ونفس أولوية VIP، ولا توجد
  Collection ثانية للطلبات.
- كل مراجع صور Experience الثمانية وصور Fuel والصوتين المستخدمين موجودة محليًا
  ومعلنة في `pubspec.yaml`.
- Outside Run أُضيف كـFeature مستقلة داخل نفس التطبيق ومشروع Firebase، من غير
  تغيير Bundle IDs أو Auth أو مسارات المراحل السابقة.

## بوابات التحقق المنفذة داخل الحزمة

- Parse هيكلي لكل ملفات Dart تحت `lib/` و`test/`، بلا `ERROR` أو Missing Nodes.
- فحص مستقل لعدم تكرار named arguments أو formal parameters.
- تنسيق ملفات Outside Run والاختبارات باستخدام Dart formatter متوافق.
- فحص أن كل `Image.asset` و`AssetSource` المشار إليها موجودة فعليًا.
- فحص JSON لـ`.firebaserc` و`firebase.json` و`firestore.indexes.json` وWeb
  manifests، وفحص بنية `pubspec.yaml`.
- تمرير `firestore.rules` على Firebase Security Rules ESLint parser الرسمي
  المبني على الـANTLR grammar المستخدمة في Firebase: صفر أخطاء وصفر تحذيرات،
  مع مراجعة Field allowlists وانتقالات الحالات و`getAfter()`.
- اختبارات Domain المضافة تغطي حالة توزيع نسبية، بواقي قرش حتمية، تطابق
  الإجمالي، ورفض خصم أكبر من الفاتورة.
- فحص ZIP النهائي وفتحه في مجلد مؤقت ثم إعادة تشغيل فحوص البنية عليه.

## بوابات Production المتبقية

بيئة إعداد الحزمة لا تحتوي Flutter/Dart SDK ولا تسجيل دخول Firebase. لذلك لا
يجوز اعتبار النقاط التالية منفذة هنا أو الادعاء بنتيجتها:

1. `flutter pub get && flutter analyze && flutter test` على جهاز المشروع.
2. نشر `firestore.rules` و`firestore.indexes.json` على `fomo-pantry`.
3. اختبار Emulator أو مشروع Staging بحساب Employee وحساب Organizer/Admin.
4. Visual QA على موبايل صغير وChrome Wide، مع Reduce Motion وفقد الشبكة.

هذه ليست Features ناقصة في الكود؛ هي بوابة التشغيل والنشر اللازمة لأي ختم
Production. سيناريو الاختبار المحدد موجود في `RELEASE_4_0_AR.md`.

## القرار التالي

بعد نجاح البوابات الأربع السابقة، المرحلة التالية في الخريطة هي
`5.0 — Culture Lab`: Send a Boost، Pantry Roulette، Wishlist، Daily Poll
والـAgency presets المرحة. لا يبدأ 6.0 قبل إقفال 5.0.
