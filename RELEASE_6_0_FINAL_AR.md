# FOMO Club 6.0 — التسليم النهائي

تاريخ الإقفال: 9 أغسطس 2026  
رقم النسخة: `6.0.0+14`  
حالة التسليم: **المصدر النهائي جاهز للفحص والبناء والتوقيع**

## الخلاصة

النسخة 6.0 تقفل كل المراحل السابقة داخل تطبيق Flutter واحد ومشروع Firebase
واحد. لا يوجد تطبيق منفصل لأي مرحلة، ولا قاعدة بيانات موازية، ولا زر تقني يظهر
للموظف كي ينشر Poll أو يعمل Sync.

هذه نسخة مصدر نهائية، وليست APK/AAB/IPA موقعة. ملفات المتاجر لا يمكن إصدارها
بأمان من غير Flutter SDK وبيانات توقيع Android وحساب Apple الخاصين بصاحب
التطبيق. خطوات الإقفال موجودة بالكامل في `FINAL_RELEASE_GUIDE_AR.md`.

## ما اتقفل في Culture Lab

- اتشال أي جرس أو زر صوت/كتم ظاهر من رحلة Culture Lab.
- سبعة مؤثرات محلية قصيرة تشتغل تلقائيًا في اللحظة المناسبة: Boost، Secret
  Drop، Choose For Me، Roulette، Barista، Latecomer وPoll/Wishlist.
- كل تشغيل يأخذ اختلافًا خفيفًا وآمنًا في الصوت والسرعة؛ تعطل الصوت أو الـHaptic
  لا يعطل الطلب أو التصويت أو الانتقال.
- النصوص الظاهرة عربية مصرية خفيفة، ورسائل الفشل قصيرة ومفهومة ومن غير
  Firebase/Firestore/Exception.
- رسائل الخطأ العامة تظهر على سطح Dark بأيقونة تنبيه ذهبية، وليس صندوقًا أحمر
  تقنيًا. تنبيهات التحقق داخل الـComposer تستخدم الذهبي أيضًا.
- Daily Poll يتجهز تلقائيًا من سبعة قوالب مصرية دوارة بثلاث إجابات.
- Cloud Functions تجهز دليل الفريق والـPoll والـWeekly Recap تلقائيًا.
- لا توجد أدوات Publish/Sync للموظف أو Admin. زر «انشر الفكرة» يخص فقط إضافة
  فكرة Wishlist عادية من العضو، وليس نشر إعدادات أو بيانات Backend.

## Phase 6 — Release Polish

- Push Notifications مرتبطة بالدور للطلبات والـBoost والضيوف وOutside Run، مع
  فتح الوجهة الصحيحة من الإشعار.
- FCM token يتربط بالحساب الحالي ويتشال عند تسجيل الخروج حتى لا يستقبل الجهاز
  إشعارات الحساب السابق.
- Remote Config يتحكم في Feature Flags واللون والجمل المرحة من غير تعطيل أول
  Frame، مع Defaults محلية آمنة.
- Analytics مقفولة افتراضيًا من Android وiOS، ولا تعمل إلا بعلم Remote Config
  الصريح. الأحداث والـParameters مقيدة بقائمة عامة لا تحتوي اسمًا أو إيميلًا
  أو محتوى طلب أو ملاحظات.
- Firestore Rules تمنع الـClient من كتابة Daily Poll أو Weekly Recap، وتمنع
  قراءة notification tokens.
- App Icon وSplash بهوية FOMO السوداء/النيون، وAndroid Notification Channel
  مضاف، وملف Push entitlement موجود لـiOS.
- Release signing hook موجود في Gradle، مع ملف مثال منفصل لا يحتوي أسرارًا.
- سكربتا `verify_release.sh` و`verify_release.bat` يشغلان Flutter checks ثم
  اختبارات Functions وSecurity audit للحزم.

## نتيجة الفحص داخل بيئة التسليم

| الفحص | النتيجة |
| --- | --- |
| Parse لكل JSON وplist و`pubspec.yaml` | ناجح |
| توازن Dart والـrelative imports والأصول | ناجح |
| ملفات WAV المحلية | 11 ملفًا سليمًا بنيويًا |
| `node --check` للـFunctions | ناجح |
| اختبارات الخصوصية والقوالب | 5/5 ناجحة |
| `npm audit --omit=dev --audit-level=high` | 0 ثغرات |
| `flutter analyze` و`flutter test` | بوابة خارجية؛ Flutter SDK غير متاح في بيئة التسليم |
| APK/AAB/IPA وتجربة جهازين | بوابة خارجية تحتاج SDK والتوقيع وحسابات المتاجر |

التفاصيل القابلة للتسليم موجودة في `SOURCE_VERIFICATION_6_0_AR.md`.

## ملفات التسليم الأساسية

- `FINAL_RELEASE_GUIDE_AR.md` — تشغيل Firebase وبناء Android وiPhone والنشر.
- `PHASE_AUDIT_6_0_AR.md` — مراجعة ربط كل المراحل والخصوصية والصلاحيات.
- `SOURCE_VERIFICATION_6_0_AR.md` — نتيجة الفحوصات التي تم تنفيذها فعلًا.
- `SETUP_AR.md` — تشغيل سريع بحسابين.
- `ROADMAP_AR.md` — سجل كل المراحل وحالتها الحقيقية.

## بوابات يقررها صاحب التطبيق

1. اعتماد Package/Bundle ID مملوك لـFOMO قبل أول Upload للمتاجر.
2. تسجيل المعرف الجديد في Firebase ثم تشغيل `flutterfire configure`.
3. إنشاء Android upload key وحفظه خارج المستودع.
4. اختيار Apple Team والـDistribution profile ورفع APNs key إلى Firebase.
5. تشغيل مصفوفة القبول على Android وiPhone حقيقيين بحساب Employee وحساب
   Pantry/Admin.

لا ينبغي رفع المعرفات الحالية `com.example...` إلى أي متجر عام؛ هي باقية فقط
حتى لا ينكسر اتصال مشروع Firebase التجريبي قبل قرار المالك.

