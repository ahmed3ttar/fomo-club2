# دليل الإصدار النهائي — FOMO Club 6.1

هذا الدليل ينقل النسخة `6.1.2+17` من المصدر إلى Firebase وGuest Web Portal ثم Android وiPhone.
نفّذ الخطوات بالترتيب، ولا ترفع أي artifact إلى متجر قبل حسم المعرف النهائي.

## 1) قرارات لا بد أن يملكها صاحب التطبيق

| القرار | الموجود الآن | المطلوب قبل المتجر |
| --- | --- | --- |
| Android Application ID | `com.example.fomo_pantry` | معرف مملوك للبراند، مثل بنية `com.<domain>.club` بعد اعتماد الدومين |
| iOS Bundle ID | `com.example.fomoPantry` | نفس المعرف المملوك أو نظيره المعتمد في Apple |
| Firebase project | `fomo-pantry` | تأكيد أنه مشروع Production أو إنشاء مشروع Production مستقل |
| Android signing | Hook موجود، ولا توجد مفاتيح داخل المصدر | Upload key محفوظ في Secret storage |
| Apple signing | Entitlement موجود | Apple Team + App ID + Distribution profile |

Google Play يثبت Package name بعد رفع أول artifact للتطبيق؛ لذلك **لا ترفع
`com.example...` حتى على Internal Testing داخل سجل التطبيق النهائي**. راجع
[تعليمات Google Play للاختبار الداخلي](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en).

## 2) تجهيز محطة البناء

### Android أو الفحص العام

- Flutter stable يدعم Dart `3.12.2` حسب `pubspec.yaml`.
- Android Studio وAndroid SDK وJDK 17.
- Node.js 22 وFirebase CLI حديث.
- FlutterFire CLI.

```bash
flutter --version
dart --version
java -version
node --version
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase --version
```

### iPhone

البناء والتوقيع النهائيان يحتاجان macOS وXcode مدعومًا حاليًا من App Store
Connect وعضوية Apple Developer. راجع
[Flutter iOS setup](https://docs.flutter.dev/platform-integration/ios/setup)
و[إصدارات Xcode المدعومة للرفع](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/).

## 3) اعتماد المعرف وإعادة ربط Firebase

اعمل هذه الخطوة مرة واحدة قبل إصدار المتاجر. احتفظ بنسخة من المصدر أولًا.

### Android

1. غيّر `namespace` و`applicationId` في `android/app/build.gradle.kts`.
2. انقل `MainActivity.kt` من مسار
   `android/app/src/main/kotlin/com/example/fomo_pantry/` إلى مسار الحزمة الجديدة.
3. غيّر سطر `package` أعلى `MainActivity.kt` إلى المعرف الجديد.

### iOS

1. افتح `ios/Runner.xcworkspace` في Xcode.
2. اختر **Runner → Signing & Capabilities**.
3. غيّر Bundle Identifier لكل Build Configuration إلى المعرف المعتمد.
4. اختر Apple Team الصحيح، ولا تستخدم Personal Team للإصدار العام.

### Firebase

سجّل Android app وiOS app بالمعرفين الجديدين داخل المشروع الصحيح، ثم من جذر
`fomo_club` شغّل:

```bash
firebase login
firebase use fomo-pantry
flutterfire configure --project=fomo-pantry --platforms=android,ios
```

راجِع أن العملية حدّثت `lib/firebase_options.dart` وملفات المنصات، وأن
`android/app/google-services.json` يطابق المعرف الجديد. لا تنسخ config من
تطبيق Firebase قديم بمعرف مختلف. هذا هو المسار الرسمي في
[Firebase setup for Flutter](https://firebase.google.com/docs/flutter/setup).

## 4) إعداد Firebase 6.1 والـGuest Web Portal

1. فعّل Email/Password من **Authentication → Sign-in method**.
2. فعّل **Anonymous** من نفس الصفحة؛ ده حساب مؤقت للضيف اللي داخل من الـQR،
   ومش بديل لحسابات الموظفين.
3. أنشئ Firestore في المنطقة المناسبة لسياسة الشركة.
4. تأكد من Billing plan يسمح بنشر Cloud Functions المجدولة والـCallable Functions.
5. ابنِ بوابة الضيف ثم انشر كل مكونات Firebase من جذر المشروع:

```bash
flutter pub get
flutter build web --release
cd functions
npm ci
npm run check
npm audit --omit=dev --audit-level=high
cd ..
firebase deploy --only firestore:rules,firestore:indexes,functions,remoteconfig,hosting
```

بعد النشر افتح `https://fomo-pantry.web.app` وتأكد أن التطبيق يحمّل. قيمة
Remote Config الافتراضية `guest_portal_base_url` هي
`https://fomo-pantry.web.app/#/guest`. لو هتستخدم Hosting site أو دومين مختلف،
غيّر القيمة إلى HTTPS URL الصحيح وانشر Remote Config قبل طباعة أي QR.

رحلة الـQR المقفولة في 6.1:

1. الموظف يفتح **الضيوف** ويعمل زيارة جديدة.
2. التطبيق يولّد كودًا عشوائيًا مؤقتًا وQR فيه HTTPS link حقيقي.
3. الضيف يمسح الـQR من كاميرا موبايله، من غير تنزيل التطبيق أو إنشاء باسورد.
4. Callable Function تراجع الكود والحالة والانتهاء، ثم تفتح له المنيو المتاحة فقط.
5. الضيف يعدّل أوردره ويبعت؛ السيرفر يعيد بناء الاسم والصورة والاختيارات من
   الـCatalog، فلا يقدر يزوّر صنف أو كمية.
6. شاشة الضيف تتحول لتتبع Live: اتسجل → بيتجهز → في السكة → وصل.

الـQR مناسب للطباعة من شاشة الـPass أو من Screenshot عالية الوضوح. اختبر الورقة
المطبوعة بكاميرا iPhone وAndroid وعلى شبكة موبايل، مش Wi‑Fi المكتب بس.

الـFunctions المجدولة تعتمد `onSchedule` وCloud Scheduler كما في
[Firebase scheduled functions](https://firebase.google.com/docs/functions/schedule-functions).

بعد النشر راقب السجلات لأول يوم وتأكد أن:

- `prepareDailyCulture` أنشأ دليل الأعضاء والـDaily Poll.
- `refreshWeeklyCultureRecap` كتب aggregate recap من غير أسماء.
- Remote Config نُشر، و`privacy_analytics_enabled` ما زال `false` لحين اعتماد
  سياسة القياس.

Remote Config يعيد Defaults محلية عند عدم الاتصال، ويمكنه تحديث السلوك بعد
النشر؛ لا تضع فيه أي سر لأن قيمه يمكن أن تصل للعميل. راجع
[Remote Config for Flutter](https://firebase.google.com/docs/remote-config/flutter/get-started).

## 5) تفعيل Push Notifications

### Android

- `POST_NOTIFICATIONS` موجود، وقناة `fomo_club_updates` تُنشأ عند تشغيل التطبيق.
- جرّب Allow وDeny على Android 13+؛ رفض الإذن لا يجب أن يمنع بقية التطبيق.
- أرسل رسالة Test من Firebase Console إلى جهاز داخلي ثم جرّب background وtap.

### iPhone / APNs

1. أنشئ APNs Authentication Key من Apple Developer Account أو استخدم key
   الشركة المعتمد.
2. ارفع الـKey ID والـTeam ID وملف `.p8` في **Firebase Console → Project
   Settings → Cloud Messaging → Apple app configuration**.
3. في Xcode فعّل **Push Notifications** و**Background Modes → Remote
   notifications** للـRunner تحت App ID النهائي.
4. دع Xcode يدير الـentitlements والـprovisioning، ثم افحص Entitlements داخل
   Release Archive؛ لا تعتمد على Development profile للإصدار.
5. جرّب الإشعار على iPhone حقيقي، لأن Simulator ليس بوابة قبول كافية.

FCM يمرر إشعارات Apple عبر APNs؛ راجع
[إعداد FCM لتطبيقات Apple](https://firebase.google.com/docs/cloud-messaging/ios/get-started)
و[استقبال الرسائل في Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages).

## 6) أول Admin والحسابات التجريبية

1. أنشئ حساب Admin في Firebase Authentication.
2. سجّل دخوله مرة واحدة ليُنشأ `users/{uid}`.
3. من Firestore غيّر `role` إلى String `admin` و`active` إلى Boolean `true`.
4. من **Command Center → Team** فعّل حساب Employee وحساب Pantry للاختبار.
5. لا تضع كلمة مرور أو Admin UID داخل الكود أو Remote Config.

## 7) مصفوفة فحص المصدر

### macOS أو Linux

```bash
chmod +x verify_release.sh
./verify_release.sh
```

### Windows

```powershell
verify_release.bat
```

يجب أن تمر هذه الأوامر كلها قبل أي build:

- `flutter pub get` — وينشئ `pubspec.lock`؛ احفظه مع فرع الإصدار.
- `flutter analyze` — صفر errors.
- `flutter test` — كل الاختبارات ناجحة.
- `npm run check` — syntax و9 privacy/guest/domain tests.
- `npm audit --omit=dev --audit-level=high` — صفر high/critical.

## 8) اختبار القبول بحسابين

استخدم جهاز Employee وجهاز Pantry/Admin، ويفضل Android وiPhone:

1. Login، pending approval، role routing وlogout.
2. Standard order ثم `pending → preparing → on_the_way → served` مع Push.
3. Scheduled وEmergency وتأكيد ترتيب Queue والـcooldown.
4. Guest Session، ثم امسح الـQR من Incognito/موبايل من غير Login، ابعت أوردر
   مخصص، وحرّكه من البانتري حتى `served` وتأكد أن التتبع Live.
5. اقفل الزيارة أو استنى انتهاء الـPass وتأكد أن إرسال أوردر جديد يترفض برسالة
   مفهومة، وأن بيانات الـHost والكود لا تظهر في واجهة الضيف.
6. Outside Run بحسابين، قفل الفاتورة، ومطابقة مجموع الحصص للإجمالي بالقروش.
7. Culture Lab: Boost/claim، Secret Drop، الستة Presets، Choose For Me،
   Roulette، Wishlist، Daily Poll، Barista وLatecomer.
8. تأكد أن لا زر صوت أو جرس ظاهر، وأن المؤثرات تلقائية ومتنوعة وغير مزعجة.
9. افصل الإنترنت وارجع؛ الواجهة لا تعرض Firebase error ولا صندوقًا أحمر تقنيًا.
10. سجّل الخروج وتأكد أن الجهاز لا يستقبل إشعارات الحساب السابق.
11. فعّل Reduce Motion من النظام وتأكد أن الرحلات تظل قابلة للاستخدام.

لا تعتمد النسخة إذا فشل أي سيناريو؛ أصلح، ارفع build number، وأعد المصفوفة.

## 9) اختبار صلاحيات الأدمن من غير كود

بحساب Admin افتح **لوحة التحكم**:

1. من **المخزون → مكوّن جديد** أضف اسمًا وكمية ووحدة وحد التنبيه.
2. من **المنيو → صنف جديد** اكتب الاسم والوصف، اختار صورة مضمّنة أو HTTPS
   image URL، وحدد المكوّنات والاختيارات والمود.
3. افتح حساب Employee وGuest QR وتأكد أن الصنف ظهر لو كل مكوّناته متاحة.
4. صفّر كمية مكوّن وتأكد أن الصنف بقى غير متاح من غير تسريب رقم المخزون للموظف.
5. رجّع الكمية، عدّل الصنف، اقفله وافتحه بالسويتش، ثم اختبر الحذف بصنف تجريبي.

حساب Pantry يقدر يحدّث الكميات والتنبيهات، لكن إنشاء/تعديل/حذف تعريف صنف كامل
محجوز للأدمن في Firestore Rules.

## 10) توقيع وبناء Android

أنشئ Upload key مرة واحدة واحفظه في Secret storage خارج المستودع:

```bash
keytool -genkeypair -v \
  -keystore fomo-club-upload.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias fomoClub
```

1. انسخ `android/key.properties.example` إلى `android/key.properties` محليًا.
2. ضع المسار وكلمات السر الحقيقية. الملف مستبعد من Git ولا يدخل الـZIP.
3. نفّذ:

```bash
flutter clean
flutter pub get
flutter build appbundle --release
flutter build apk --release --split-per-abi
```

الناتج الأساسي للمتجر:

```text
build/app/outputs/bundle/release/app-release.aab
```

اتبع [دليل Flutter الرسمي لبناء Android](https://docs.flutter.dev/deployment/android)
وفعّل Play App Signing؛ Google يدير app signing key بينما تحتفظ أنت بالـupload
key، وفق [دليل Android signing الرسمي](https://developer.android.com/studio/publish/app-signing).

## 11) Google Play Internal Testing ثم Production

1. أنشئ سجل التطبيق بالـPackage ID النهائي فقط.
2. أكمل App access، Content rating، Target audience، Data safety، Privacy policy
   وStore listing بما يطابق الاستخدام الحقيقي.
3. ارفع `app-release.aab` إلى **Internal testing**.
4. أضف فريق QA، ثبّت من Play Store، وأعد مصفوفة الجهاز.
5. راجع pre-launch report وAndroid vitals وأصلح أي Crash/ANR.
6. بعد الموافقة الداخلية، انقل إلى Closed/Production عبر staged rollout.

Google يوصي بالبدء باختبار داخلي محدود قبل التوسع؛ راجع
[Play Console testing](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en)
و[رفع App Bundle](https://developer.android.com/studio/publish/upload-bundle).

## 12) توقيع وبناء iPhone

على macOS فقط:

```bash
flutter clean
flutter pub get
open ios/Runner.xcworkspace
```

داخل Xcode:

1. اختر Runner وApple Team والـBundle ID النهائي.
2. تأكد من Push Notifications وBackground remote notifications.
3. شغّل على iPhone حقيقي ومرر الاختبارات.
4. ارفع Build number إذا سبق استخدام `15` في App Store Connect.

ثم:

```bash
flutter build ipa --release
```

الناتج يكون داخل `build/ios/ipa/`. اتبع
[دليل Flutter الرسمي لإصدار iOS](https://docs.flutter.dev/deployment/ios).

## 13) TestFlight ثم App Store

1. أنشئ App record في App Store Connect بنفس Bundle ID.
2. ارفع الـIPA من Xcode Organizer أو Transporter.
3. انتظر Processing، ثم أضف Release notes وبيانات Beta App Review.
4. وزع أولًا على Internal Testers، وأعد مصفوفة القبول على iPhone.
5. بعد الاستقرار استخدم External TestFlight إن لزم، ثم Submit for Review.

Apple تربط الـBuild بالـBundle ID والVersion والBuild number، وكل build string
يجب أن يكون فريدًا. راجع [رفع Builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)
و[TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).

## 14) الخصوصية وبيانات المتاجر

اكتب الإفصاحات بناءً على النسخة المنشورة فعلًا، وليس نصًا عامًا. راجع على الأقل:

- Account data: UID، display name، email داخل Auth/profile.
- User content: الطلبات، الملاحظات، الضيوف والحساسيات إذا كانت مفعلة.
- Anonymous guest identity: UID مؤقت لربط QR بالأوردر والتتبع حتى انتهاء الـPass.
- Identifiers: FCM device token للحساب الحالي.
- Analytics: Off افتراضيًا؛ لو تم تفعيله لاحقًا حدّث الإفصاحات وسياسة الخصوصية
  قبل النشر.
- Data deletion/access: حدد إجراء الشركة وحساب التواصل بوضوح.

لا تضع token أو secret أو service-account JSON داخل التطبيق أو مستند عام.

## 15) Versioning وRollback

- أي رفع جديد: زد build number في `pubspec.yaml`، مثل `6.1.2+18`.
- تغيير مرئي/وظيفي بعد الإقفال: استخدم `6.1.2+<new build>`.
- قبل Deploy احتفظ بنسخة من Firestore Rules وRemote Config الحالية.
- Rollback للـFeature: عطّل الـflag المناسب في Remote Config.
- Rollback للـFunctions/Rules: أعد نشر tag/commit السابق المراجع، ولا تحذف
  Collections أو حسابات أثناء الاسترجاع.
- المتاجر لا تسمح عادةً بإعادة استخدام build number؛ ارفع build جديدًا مصححًا.

## 16) Checkpoint النهائي

- [ ] Package/Bundle ID مملوك ومطابق بين Flutter وFirebase والمتجرين.
- [ ] `flutterfire configure` اتنفذ بعد تغيير المعرف.
- [ ] `verify_release` ناجح بالكامل و`pubspec.lock` محفوظ.
- [ ] Anonymous Auth مفعّل للـQR؛ Email/Password ما زال للموظفين.
- [ ] Rules وIndexes وFunctions وRemote Config وHosting منشورة.
- [ ] QR مطبوع اتجرّب على iPhone وAndroid خارج شبكة المكتب، والأوردر والتتبع نجحا.
- [ ] Admin أضاف مكوّنًا وصنفًا وعدّلهما من الواجهة فقط.
- [ ] APNs وFCM مجربان في foreground/background/tap.
- [ ] اختبار الحسابين ناجح على Android وiPhone.
- [ ] AAB موقع ومر على Internal Testing.
- [ ] IPA موقع ومر على TestFlight.
- [ ] Privacy/Data safety/App access/store listing مكتملة وصادقة.
- [ ] لا secrets أو keystore أو `.p8` أو service account داخل المصدر.
