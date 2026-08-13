# FOMO Club 6.1.1 — النسخة المصححة

تاريخ الإقفال: 11 أغسطس 2026  
رقم النسخة: `6.1.1+16`  
الحالة: **المصدر جاهز لبناء Flutter ونشر Firebase واختبار الجهاز**

## اللي اتقفل في النسخة دي

### Patch التجميع 6.1.1

- اتصلح فاصل `loading` داخل `auth_gate.dart`، وهو سبب أخطاء `Expected ')'`
  وغياب معامل `error` والـstack trace المتسلسل على Chrome.
- اتضاف استيراد Flutter Cupertino المطلوب لـ`CupertinoPageTransitionsBuilder`
  في `app_theme.dart`.
- فحص المصدر بقى يرفض تلقائيًا أي Named Argument منتهي بـ`;`، ويتأكد من وجود
  استيراد Cupertino عند استخدام انتقالات iOS.
- ملف `6.1.0+15` السابق ملغى؛ استخدم `6.1.1+16` فقط.

### الاتجاه والـBottom Bar

- التطبيق بقى LTR ثابت بصريًا؛ العربي ما بيقلبش ترتيب الكروت والأيقونات والـHero
  والـnavigation.
- اتشالت كل RTL overrides من `lib/`، مع الاحتفاظ بخط Cairo المحلي وتشكيل العربي.
- Bottom bar الموظف اتبنت كـSafeArea glass dock بارتفاع ثابت وخمس خانات مرنة،
  والاسم جوه `FittedBox` عشان ما يدخلش في اللي جنبه على الموبايلات الصغيرة.
- Bottom bar البانتري/الأدمن بقت SafeArea بارتفاع 72 وتظهر Label للخانة المختارة
  بس، فمفيش قص أو تزاحم مع home indicator.

### المصري بدل الترجمة الحرفية

- الاسم القديم «معمل المزاج» اتشال من التطبيق واتبدل بـ«ركن الروقان».
- اتكتبت من جديد نصوص Login وEmployee Home والمنيو والتخصيص والCart والمخزون
  والضيافة وOutside Run والتتبع بمصري طبيعي، مع الحفاظ على كلمات الشغل اللي
  بنستخدمها فعلًا زي Meeting وPitch وFeedback وDeadline.
- الـ30 صنف الأساسيين خدوا أسماء أو أوصاف واختيارات مصرية؛ Seed Version اترفع
  إلى 4 عشان التحديث يوصل للـCatalog الموجود من غير تصفير الكميات أو فتح صنف
  الأدمن كان قافله.

### إدارة المنيو والمخزون من التطبيق

- Admin يقدر يضيف أو يعدّل مكوّن مخزون كامل: الكود، الاسم، الكمية، الوحدة، حد
  التنبيه، القسم وترتيب الظهور.
- Admin يقدر يضيف أو يعدّل أو يمسح صنف من المنيو: الاسم، الوصف، القسم، الصورة،
  المكوّنات، الأحجام، الأنواع، السكر، اللبن، الحرارة، المود، Signature وحالة النشر.
- الصورة ممكن تكون Asset جاهز أو HTTPS image URL؛ كل شاشات المنيو والضيف
  والتفاصيل بقت تدعم الاتنين مع Loading وFallback.
- Pantry يفضل مسؤولًا عن الكميات، بينما تعريف صنف كامل محمي للأدمن في Rules.
- لو مكوّن خلص، Availability الصنف تتحدث تلقائيًا؛ الموظف والضيف لا يقرآن رقم
  المخزون أو حد التنبيه.

### QR حقيقي للضيف

- QR الزيارة بقى HTTPS link على Firebase Hosting بدل deep link محتاج التطبيق.
- الضيف يدخل من الكاميرا، يعمل Anonymous Auth في الخلفية، ويستبدل الكود المؤقت
  بصلاحية تنتهي مع الـPass.
- `redeemGuestPass` لا يرجّع اسم أو إيميل الـHost ولا `access_code`.
- `placeGuestOrder` يعيد التحقق على السيرفر من الصنف وحالته واختياراته وكميته؛
  الاسم والصورة لا يُوثق فيهما من الموبايل.
- الضيف يختار ويخصص ويراجع ويبعت من المتصفح من غير تنزيل التطبيق أو باسورد.
- VIP pass يدخل VIP priority، وكل أوردر Guest يظهر للبانتري مع تعليمات الحساسية
  والأوضة.

### تتبع الأوردر

- اتضاف Tracker موحّد للموظف والضيف بأربع مراحل: اتسجل، بيتجهز، في السكة، وصل.
- كل مرحلة لها Icon وخط Progress ولون حسب الحالة، مع رقم مختصر للأوردر وآخر وقت
  حركة ورسالة Live مصرية.
- الإلغاء والانتهاء وانتهاء صلاحية QR لهم حالات مفهومة بدل Spinner أو Error تقني.

## الخصوصية والصلاحيات

- `guest_access/{uid}` يكتبه Backend فقط، وينتهي بوقت الزيارة، ومقفول تمامًا
  أمام قراءة أو كتابة الـClient.
- ملف `guest_sessions` الكامل بما فيه بيانات الـHost والكود مش مقروء للضيف؛
  الـCallable Function بترجّع نسخة مصغرة آمنة فقط.
- Guest يقرأ الـCatalog الآمن وأوردراته المرتبطة بنفس Session/UID فقط.
- Raw inventory يظل Pantry/Admin فقط.
- إنشاء وتعديل وحذف Catalog definitions محجوز للأدمن؛ Pantry يقدر يغيّر
  `inventory_available` فقط ضمن المسار المحمي.
- Analytics ما زالت Off افتراضيًا، وNotification payloads لا تحتوي بيانات هوية
  أو محتوى الطلب.

## نتيجة الفحص هنا

| الفحص | النتيجة |
| --- | --- |
| Source sanity: Dart balance، JSON، assets، required files، LTR | PASS |
| Functions syntax: `index.js` و`guest.js` و`privacy.js` | PASS |
| Backend privacy/guest/domain tests | PASS — 9/9 |
| `npm audit --omit=dev --audit-level=high` | PASS — 0 vulnerabilities |
| Shell syntax لسكريبتات الفحص والنشر | PASS |
| `flutter analyze` و`flutter test` | لم يُشغّلا هنا؛ Flutter/Dart غير مثبتين |
| Firebase deploy وQR على موبايل حقيقي | بوابة مالك المشروع بعد تفعيل Anonymous |
| APK/AAB/IPA | بوابة توقيع ومتاجر خارج البيئة الحالية |

## ملفات التسليم

- `FINAL_RELEASE_GUIDE_AR.md` — النشر الكامل وGuest Hosting والمتاجر.
- `SETUP_AR.md` — تشغيل سريع وإضافة صنف وQR.
- `SOURCE_VERIFICATION_6_1_AR.md` — الفحوصات المنفذة فعلًا والبوابات المتبقية.
- `tooling/source_sanity_check.mjs` — فحص محلي من غير dependencies.
- `verify_release.sh` و`verify_release.bat` — Flutter + Functions + audit.

النسخة Source Complete، لكنها لا تُسمى منشورة Production قبل نجاح
`verify_release` على محطة Flutter، نشر Firebase، ومسح QR مطبوع على iPhone وAndroid.
