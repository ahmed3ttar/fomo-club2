# تشغيل FOMO Club 6.1 Final

هذا الملف للتشغيل السريع. خطوات Android وiPhone والنشر الكاملة موجودة في
`FINAL_RELEASE_GUIDE_AR.md`.

## المتطلبات

- Flutter stable متوافق مع Dart 3.12.2 أو أحدث ضمن نفس السلسلة.
- Android Studio وAndroid SDK لبناء Android.
- Xcode حديث على macOS لبناء iPhone؛ لا يمكن إصدار iOS من Windows.
- Node.js 22 وFirebase CLI حديث.
- مشروع Firebase الحالي `fomo-pantry`، مع تفعيل Email/Password للموظفين وAnonymous للـQR.
- خطة Firebase تسمح بنشر Cloud Functions المجدولة.

## أول تشغيل وفحص

من داخل مجلد `fomo_club`:

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
```

على Windows يمكن تشغيل المصفوفة كلها من:

```powershell
verify_release.bat
```

وعلى macOS أو Linux:

```bash
chmod +x verify_release.sh
./verify_release.sh
```

ملف `pubspec.lock` يتولد من `flutter pub get` في أول فحص للنسخة النهائية؛ احفظ
النسخة المتولدة مع فرع الإصدار قبل البناء الفعلي.

## نشر Firebase 6.1 وبوابة QR

```bash
npm install -g firebase-tools
firebase login
firebase use fomo-pantry
flutter build web --release
firebase deploy --only firestore:rules,firestore:indexes,functions,remoteconfig,hosting
```

النشر يفعّل:

- قواعد المستخدمين والطلبات والمخزون والضيوف وOutside Run وCulture Lab.
- Push Notifications للطلب والـBoost والضيف والطلب الجماعي.
- مزامنة دليل Culture Lab يوميًا من الحسابات النشطة.
- سؤال يومي مصري Funny بثلاث إجابات، يتغير تلقائيًا.
- ملخص Culture مجمّع يوميًا من غير أسماء أو ترتيب أشخاص.
- Remote Config للـFeature Flags والنكتة واللون؛ Analytics تظل مقفولة افتراضيًا.
- Guest Web Portal على Firebase Hosting، وCallable Functions للتحقق من الـPass
  وإرسال أوردر الضيف من غير تنزيل التطبيق.

لا يوجد زر نشر أو مزامنة داخل Culture Lab، ولا يحتاج الموظف أو الـAdmin إلى
أي خطوة تقنية داخل الواجهة.

## تفعيل أول Admin

1. أنشئ الحساب من **Firebase Authentication → Users**.
2. سجّل دخوله مرة واحدة في التطبيق؛ سيُنشأ `users/{uid}` كموظف غير نشط.
3. انسخ UID من **Authentication → Users**.
4. افتح **Firestore Database → users → UID**.
5. عدّل `role` إلى String قيمتها `admin`.
6. عدّل `active` إلى Boolean قيمتها `true`.
7. ارجع للتطبيق واضغط **جرّب الدخول تاني**.

بعد ذلك تُدار بقية الحسابات من **Command Center → Team**. لا تكتب `true` كنص،
ولا تعدّل الدور داخل Authentication؛ الدور والتفعيل موجودان في Firestore فقط.

## الحسابات والأدوار

| الدور | ما يظهر له |
| --- | --- |
| `employee` | Fuel Station، الطلبات، Host، Outside Run وCulture Lab |
| `pantry` | Queue، Guests، المخزون، Catalog وClub tools |
| `admin` | كل صلاحيات Pantry، بالإضافة إلى Team وإدارة الأدوار |

## إضافة مشروب أو صنف من الواجهة

1. بحساب Admin افتح **المخزون → مكوّن جديد** وسجّل الكمية والوحدة وحد التنبيه.
2. افتح **المنيو → صنف جديد** واكتب الاسم والوصف والاختيارات.
3. اختار صورة من الصور المضمّنة أو حط HTTPS image URL، ثم اربط الصنف بمكوّناته.
4. احفظ. الصنف يظهر فورًا للموظف وللضيف لو مكوّناته متاحة.

حساب Pantry يحدّث الكميات فقط؛ إنشاء تعريف صنف كامل محجوز للأدمن.

## QR الضيف

1. فعّل Anonymous provider من Firebase Authentication.
2. تأكد أن `guest_portal_base_url` في Remote Config يساوي رابط Hosting الحقيقي.
3. من حساب Employee افتح **الضيوف → ضيف عندنا** وفعّل الـPass.
4. اعرض QR وامسحه من موبايل من غير Login؛ اختار صنف وابعت.
5. حرّك الأوردر من البانتري وتأكد أن شاشة الضيف تعرض التتبع Live.

الموظف لا يرى أدوات نشر أو مزامنة أو رسائل Firebase، ولا يقرأ كميات المخزون
الخاصة؛ يرى فقط Availability على مستوى الصنف.

## الصوت والعربي

- خط Cairo مضمّن محليًا بستة أوزان ولا يحتاج إنترنت.
- لا يوجد جرس أو زر كتم أو اختيار نوع صوت في Culture Lab.
- المؤثرات السبعة محلية، قصيرة، وتعمل تلقائيًا عند الفعل المناسب مع اختلاف
  بسيط في المستوى والـPitch.
- فشل الصوت أو الـHaptics لا يمنع الطلب أو التصويت أو الانتقال.
- Guest/VIP لا يدخل Culture Lab ولا يسمع مؤثراته.

## اختبار سريع بحسابين

1. ادخل بحساب Employee وحساب Pantry على جهازين.
2. أرسل طلبًا عاديًا ثم حرّكه من Queue حتى `served`.
3. جرّب Scheduled وEmergency وتأكد من ترتيب الأولوية.
4. أنشئ Guest Session، امسح QR من متصفح خاص، ابعت أوردر ضيف وتابع رحلته Live.
5. افتح Outside Run من الحساب الأول، وأضف طلبًا من الحسابين، ثم اقفل الفاتورة
   وتأكد أن مجموع الحصص يساوي الإجمالي بالقروش.
6. افتح Culture Lab من الحسابين: Boost، Secret Drop، Funny Presets الستة،
   Choose For Me، Roulette، Wishlist، Daily Poll، Barista وLatecomer Tax.
7. تأكد أن Claim للـBoost ينشئ Order عاديًا واحدًا في نفس Queue.
8. سجّل الخروج وتأكد أن الجهاز لا يستمر في استقبال إشعارات الحساب السابق.

## حدود النسخة قبل المتاجر

الـBundle IDs الحالية ما زالت مرتبطة بتطبيقات Firebase الموجودة حتى تقدر تشغل
النسخة فورًا. قبل النشر العام اختَر معرفًا مملوكًا للبراند لا يمكن تغييره بعد
الإصدار، سجّله في Firebase وGoogle Play وApple، ثم شغّل `flutterfire configure`
واستبدل ملفات المنصات كما هو موضح في `FINAL_RELEASE_GUIDE_AR.md`.
