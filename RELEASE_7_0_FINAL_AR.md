# FOMO Club 7.0 — التسليم النهائي

الإصدار: `7.0.0+18`

## اللي اتنفّذ

- كل صنف Built-in له رسمة خفيفة مستقلة؛ صور Firestore القديمة المكررة لا
  تُستخدم للأصناف الأساسية، بينما صور الأصناف اللي يضيفها الـAdmin تفضل شغالة.
- خلفيات الدخول تحولت إلى WebP خفيف، واتشال الـblur المتكرر من الكروت، وشاشات
  التابات بتتبني عند فتحها فقط.
- مسافات السطور زادت على مستوى الـTheme، ومعالج `BidiText` يعرض الجملة حسب أول
  حرف عربي أو إنجليزي من غير ما يقلب ترتيب الواجهة نفسها.
- الباريستا فيه فلتر Work-safe يمنع الكلمات غير المناسبة حتى لو وصلت من Remote
  Config، والجمل الافتراضية كلها مناسبة للتيم.
- ألعاب محلية خفيفة: تخطي الديدلاين، تجميع البريف، وعجلة مين هيدفع؟، بالإضافة
  إلى شاشة «أنا اتفضحت».
- مشروبات Account Managers وVideo Editors وMedia Buyers وContent Creators، مع
  زر Surprise Client يرسل ضيافة طوارئ للبانتري.
- Agency Mood Meter من أوردرات اليوم، Pantry Jukebox، محفظة FOMO Coins، ومكافأة
  10 كوين عند اكتمال أوردر الموظف. Priority Bribe تخصم 50 كوين داخل Transaction
  واحدة مع إنشاء الأوردر.
- رابط مكتب ثابت: `https://fomo-pantry.web.app/#/guest`. كل Scan يبدأ Session
  ضيف جديدة مدتها 8 ساعات، بينما نفس الـQR يظل ثابتًا.
- Android Release لا يستخدم Debug signing. مفتاح التسليم الخاص موجود داخل
  الحزمة ويجب حفظه وعدم رفعه إلى GitHub عام.
- iOS Push entitlement أصبح Development في Debug وProduction في Release/Profile.

## تشغيل Firebase مرة واحدة

المشروع الموجود في الإعدادات هو `fomo-pantry`.

1. من Firebase Console افتح Authentication ثم Sign-in method وفعّل
   **Anonymous**. ده مطلوب لدخول الضيف من المتصفح من غير حساب موظف.
2. ثبّت Firebase CLI وسجّل الدخول بالحساب المالك للمشروع.
3. من جذر المشروع شغّل:

```bash
flutter pub get
flutter build web --release
cd functions
npm ci
npm run check
cd ..
firebase use fomo-pantry
firebase deploy --only firestore:rules,firestore:indexes,functions,hosting,remoteconfig
```

4. افتح التطبيق بحساب Pantry أو Admin مرة واحدة بعد الـDeploy. Seed version 5
   سيضيف مشروبات الأقسام والمخزون الجديد مع الحفاظ على تفعيل الأصناف والكميات
   المعدلة عندكم.
5. اختبر الرابط الثابت من نافذة Incognito، اكتب اسم ضيف، وابعت أوردر تجريبي.
6. من شاشة الضيافة داخل التطبيق افتح **QR المكتب الثابت** واطبعه. لا تطبع Guest
   Pass المؤقت لو هدفك كود دائم على المكتب.

Cloud Functions v2 والـScheduled Functions قد تتطلب تفعيل Billing على مشروع
Firebase. يفضّل تفعيل App Check بعد نجاح أول اختبار إنتاجي لتقليل إساءة استخدام
رابط الضيف العام.

## إصدار Android

نسخة APK مباشرة:

```bash
flutter clean
flutter pub get
flutter test
flutter analyze
flutter build apk --release
```

للنشر على Google Play:

```bash
flutter build appbundle --release
```

المخرجات المعتادة:

- `build/app/outputs/flutter-apk/app-release.apk`
- `build/app/outputs/bundle/release/app-release.aab`

بصمة SHA-256 لمفتاح Android الموجود في التسليم:

`1F:6E:EC:35:DD:A0:E3:61:79:29:90:89:A1:78:30:2A:90:06:A8:FD:8D:43:29:3F:59:48:88:DE:CB:B4:FF:38`

مهم: توقيع Release يمنع مشكلة Debug signing، لكنه لا يستطيع إلغاء رسالة Android
النظامية عند السماح بالتثبيت من مصدر خارجي. التوزيع عبر Google Play Internal
Testing أو Managed Google Play هو الطريق الصحيح لتقليل/منع قلق المستخدمين؛ لا
يوجد Flag آمن داخل التطبيق يخفي Play Protect.

## إصدار iPhone / IPA

لا يمكن توقيع IPA نهائية إلا على macOS عليه Xcode وبحساب Apple Developer. على
الـMac شغّل:

```bash
flutter clean
flutter pub get
flutter test
flutter analyze
flutter build ipa --release
```

قبل الأمر، افتح `ios/Runner.xcworkspace` في Xcode واختر Apple Team الصحيح. الإعداد
الحالي مرتبط في Firebase بالـBundle ID `com.example.fomoPantry`. للإنتاج عندك
اختياران:

- تسجّل نفس الـBundle ID في Apple Developer؛ أو
- تبعت الـBundle ID النهائي وApple Team ID، وتضيف iOS App بنفس الـBundle ID في
  Firebase ثم تستبدل إعداد iOS في `lib/firebase_options.dart`.

Push Notifications تحتاج APNs Key أو Certificate مربوطًا بـFirebase Messaging،
والـProvisioning Profile لازم يحتوي Push entitlement.

## الداتا المطلوبة منك قبل نشر Store Production

- الاسم النهائي للـAndroid Application ID والـiOS Bundle ID لو مش هتستخدم القيم
  الحالية.
- Apple Team ID وحساب/Certificate التوزيع لإنشاء IPA موقّعة.
- وصول Firebase للمشروع `fomo-pantry` لتنفيذ الـDeploy وتفعيل Anonymous Auth.
- حساب Google Play لو الهدف إزالة تجربة الـsideloading وتوزيع نسخة موثوقة.

## فحوصات التسليم

تم التحقق من الحزمة دي فعليًا باستخدام Flutter `3.44.9` وDart `3.12.2`:

- `flutter analyze --no-pub`: النتيجة `No issues found`.
- `flutter test --no-pub`: عدد `36` اختبار، وكلهم نجحوا.
- `flutter build web --release --no-pub`: Release compile نجح، بما فيه Wasm dry
  run.
- `npm run check` داخل `functions`: عدد `12` اختبار Backend، وكلهم نجحوا.
- مفتاح Android اتراجع بـ`keytool`: RSA 3072 / SHA-256 وصالح حتى 2053.

بيئة التسليم الحالية Linux لا تحتوي Android SDK أو Xcode، لذلك إنشاء AAB/IPA
نفسهما يظل خطوة منصة على جهاز التطوير: Android Studio/Android SDK للأندرويد،
وmacOS/Xcode وApple signing للآيفون. غياب الأداتين مش خطأ Dart أو Flutter في
السورس، لكنه شرط لا يمكن استبداله داخل المشروع.

```bash
node tooling/source_sanity_check.mjs
cd functions && npm run check
```

الفحص الأول يراجع توازن ملفات Dart، الملفات والأصول المطلوبة، النسخة، صور المنيو
الفريدة، توقيع Android، Callables الـQR، وTriggers المود والكوينز. الفحص الثاني
يشغّل Syntax checks و12 اختبار Backend مستقل.
