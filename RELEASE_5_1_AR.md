# FOMO Club 5.1 — العربي والـFunny Sounds

> هذا ملف أرشيفي لنسخة 5.1. النسخة النهائية 6.0 ألغت زر الصوت وألغت نشر
> الـPoll/Recap ومزامنة الدليل من الواجهة؛ كل ذلك أصبح تلقائيًا. استخدم
> `RELEASE_6_0_FINAL_AR.md` و`FINAL_RELEASE_GUIDE_AR.md` للتسليم الحالي.

هذه Patch فوق نفس تطبيق 5.0 ونفس مشروع Firebase ونفس الحسابات والـCollections.
رقم النسخة `5.1.0+13`. لم تتغير Bundle IDs أو Firebase Options أو Priority
Engine أو مخطط المخزون والطلبات.

## ما اتصلّح

- أصبحت رحلة Culture Lab الظاهرة عربية وRTL: المرح، الدفعات، الأفكار، سؤال
  اليوم، المراجعة الشخصية وملخص الأسبوع.
- أصبحت مداخل `معمل المزاج` و`ابعت دفعة` ظاهرة بالعربي في Employee Home،
  ومدخل `معمل المزاج` ظاهر في Command Center.
- تم تضمين Cairo محليًا بأوزان 400 و500 و600 و700 و800 و900، وتطبيقه من
  `AppTheme` على التطبيق بدل الاعتماد على الخط الافتراضي.
- كل الـFunny Presets أصبحت ظاهرة في شريط مستقل، والضغط على أي واحد يفتح
  Composer والاختيار جاهز:
  - من غير مناسبة.
  - كبّر اللوجو شوية كمان.
  - الاجتماع اللي كان ينفع إيميل.
  - رشوة الساعة 4:59.
  - مود العصف الذهني جدًا جدًا.
  - استغاثة كريتيف.
- أضيفت 8 جمل عربية للباريستا الساخر بدل الجمل الإنجليزية فقط.
- Poll اليوم وقوالبه السبعة أصبحت عربية. لو مستند اليوم اتعمل قبل التحديث،
  فتح Culture Lab بحساب Admin يغيّر السؤال والاختيارات للعربي ويحافظ على
  `votes/{uid}` الموجودة.

## الساوندات

كل الملفات أصلية ومحلية ولا تحتاج إنترنت:

| اللحظة | الملف | المدة التقريبية |
| --- | --- | ---: |
| إرسال Boost أو إضافة فكرة | `culture_boost_sent.wav` | 0.72 ثانية |
| إرسال Secret Drop | `culture_secret_drop.wav` | 0.86 ثانية |
| Choose For Me | `culture_choose_for_me.wav` | 0.64 ثانية |
| إعلان فائز الروليت | `culture_roulette_win.wav` | 1.72 ثانية |
| Roast جديد أو اختيار Funny Preset | `culture_barista_roast.wav` | 0.76 ثانية |
| فتح Latecomer Tax | `culture_latecomer_bell.wav` | 0.82 ثانية |
| Poll/Wishlist vote | `culture_poll_vote.wav` | 0.34 ثانية |

زر الصوت أعلى Culture Lab يكتم الساوندات للجلسة الحالية. الصوت يبدأ من Actions
مقصودة من المستخدم، وداخل `try/catch`؛ فشل التشغيل أو غياب Haptics لا يمنع أي
كتابة أو Navigation.

## مراجعة الأفكار المرحة

| الفكرة | الواجهة العربية | الربط الحقيقي | الساوند |
| --- | --- | --- | --- |
| Send a Boost | نعم | نفس Catalog وOrders | Boost/Secret |
| Funny Presets الستة | ظاهرة مباشرة | Preset محفوظ داخل Boost | Roast عند الاختيار |
| Secret Treat Drop | نعم | يخفي المرسل حتى Claim | Secret shimmer |
| Social/Midnight/Team Bundle | نعم | 2–8 Boosts داخل Batch | Boost sent |
| Choose For Me | نعم | نفس Item Detail وOrder Queue | Choice cue |
| Pantry Roulette | نعم | الفائز من المنضمين فقط | Spin/win cue |
| Sarcastic Barista | 8 جمل عربية | Employee فقط | Roast cue |
| Latecomer Tax | نعم | لا تخزين ولا عقوبة | Bell cue |
| Wishlist | نعم | Vote/Archive كما في 5.0 | Vote cue |
| Daily Poll | نعم | صوت واحد لكل UID | Vote cue |
| Weekly Recap | نعم | Totals فقط بلا أسماء | بلا صوت تلقائي |
| Caffeine Check-in | نعم | بيانات الحساب نفسه | بلا تشجيع استهلاك |

## الحدود التي لم تتغير

- Creative SOS لا يكتب `emergency` ولا يتجاوز الدور.
- Latecomer Tax لا ينشئ مبلغًا أو مخالفة أو نقاطًا.
- الضيوف لا يدخلون Culture Lab ولا يسمعون ساونداتها.
- الموظف لا يقرأ `ingredients`، وCulture Lab يعتمد على Availability الآمنة في
  `catalog`.
- لا توجد Queue أو قاعدة بيانات موازية؛ Claim الـBoost يظل Transaction واحدة
  تنشئ Order قياسية.

## التشغيل بعد فك الضغط

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:rules,firestore:indexes
flutter run
```

بعد النشر، افتح `معمل المزاج` مرة بحساب Admin لضمان مزامنة دليل الأعضاء وتحديث
Poll اليوم للعربي. نشر قواعد 5.1 آمن حتى لو كانت قواعد 5.0 منشورة لأنها تحافظ
على نفس المسارات والصلاحيات.

## بوابة القبول المرئية

1. افتح Employee Home وتأكد أن `معمل المزاج` و`ابعت دفعة` بالعربي.
2. افتح الشاشة على موبايل صغير وتأكد أن الاتجاه RTL وخط Cairo ظاهر من غير قص.
3. مرّر شريط الأعذار وتأكد أن الستة ظاهرين وأن كل Card يفتح الاختيار نفسه.
4. جرّب زر الصوت: ON ثم OFF، وتأكد أن الـActions تعمل في الحالتين.
5. جرّب Boost عادي وSecret Drop وChoose For Me والروليت والباريستا وLatecomer
   Tax وPoll vote، وتأكد أن كل Cue مناسب وقصير.
6. جرّب Creative SOS وتأكد أن الطلب Standard.
7. افتح Guest Pass وتأكد أن Culture Lab والساوندات لا تظهر.
8. اختبر `Reduce Motion`؛ الحركة تختصر كما في 5.0، بينما الصوت يظل تحت زر الكتم.

بيئة تجهيز الحزمة لا تحتوي Flutter SDK أو جلسة Firebase؛ لذلك تبقى أوامر
`flutter analyze/test` والنشر وتجربة الجهاز بوابات تشغيل مطلوبة قبل ختم
Production.
