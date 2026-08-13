# خريطة بناء FOMO Club

آخر تحديث: النسخة النهائية النظيفة `6.1.2+17`

## القرار المعماري

FOMO Club سيظل **تطبيقًا واحدًا، ومستودع كود واحدًا، ومشروع Firebase واحدًا**.
لن يكون لكل مرحلة تطبيق أو كود منفصل. كل مرحلة تضيف Feature مستقلة داخل نفس
المشروع، وتستخدم نفس الحسابات والصلاحيات والـDesign System.

```text
lib/
├── core/                    الهوية، الثيم، الصوت، الأدوات المشتركة
└── features/
    ├── auth/                الدخول، الحسابات، الصلاحيات
    ├── employee/            الـHome والرحلة الرئيسية للموظف
    ├── fuel/                المنيو والتخصيص والسلة وMy Usual
    ├── orders/              الطلب والتتبع والـHistory
    ├── pantry/              Queue والمخزون وتجهيز الطلبات وTeam/Admin
    ├── hospitality/         الضيوف والاجتماعات وVIP
    ├── guest/               بوابة QR والطلب والتتبع من الويب
    ├── outside_run/         الطلب الجماعي وتقسيم الحساب
    ├── culture_lab/         Boost وRoulette وWishlist والأفكار المرحة
    └── notifications/       الإشعارات والأحداث
```

مجلدات الـFeatures الجديدة ستُنشأ عند بدء تنفيذها؛ لن نضيف مجلدات فارغة أو
شاشات وهمية لمجرد إظهار أن الخاصية موجودة.

## الوضع الحالي الحقيقي

| الرمز | المعنى |
| --- | --- |
| ✅ | منفّذ ويعمل في النسخة الحالية |
| 🧪 | منفّذ ويحتاج تحقق تشغيل نهائي على Flutter |
| ⏳ | متفق عليه ولم يبدأ تنفيذه بعد |

| الجزء | الحالة الآن |
| --- | --- |
| هوية FOMO Club وشاشة After-hours Member Pass النهائية | ✅ |
| FOMO Sonic Logo بدون زر تحكم | ✅ |
| Firebase Login وملفات المستخدمين | ✅ |
| Employee / Pantry Crew / Admin | ✅ |
| تفعيل الحسابات وإدارة الأدوار | ✅ |
| Fuel Station: المنيو والتخصيص والسلة والتتبع | ✅ |
| Mood Ordering وSignature Drinks وMy Usual وHistory | ✅ |
| Pantry Queue وIngredient Stock وPriority Engine | ✅ |
| Ultra-Luxury Employee Home وItem Detail وHero Journey | 🧪 نسخة 2.1 جاهزة للكود وتنتظر تشغيل الجهاز |
| Cinematic Agency Login وحقول Glass Capsule والحركة المتدرجة | 🧪 محدثة في 3.0 بخلفية FOMO الأصلية وBlur محلي خفيف |
| Hospitality وVIP: Guest Sessions وGold Queue وQR وRoom Protocols | 🧪 نسخة 3.0 جاهزة للكود وتنتظر تشغيل الجهاز ونشر القواعد |
| Living UX والصور وصوت الخروج والمخزون الخاص الموسّع | 🧪 نسخة 3.1 جاهزة للكود وتنتظر تشغيل الجهاز ونشر القواعد |
| Outside Run: الطلب الجماعي وتقسيم الحساب | 🧪 نسخة 4.0 مكتملة في الكود وتنتظر تشغيل الجهاز ونشر القواعد |
| Culture Lab: Boost وRoulette وWishlist وPulse | 🧪 نسخة 5.1 عربية بالخط والساوندات ومكتملة في الكود وتنتظر تشغيل الجهاز |
| Release Polish 6.0: Push وRemote Config وPrivacy وStore readiness | 🧪 مكتمل في المصدر وينتظر Flutter/device/signing gates |
| Final 6.1: LTR ثابت، مصري طبيعي، Admin CRUD، Guest Web QR وLive Tracking | 🧪 مكتمل في المصدر وينتظر Flutter/Firebase/device gates |

## خطة التسليم المترابطة

### الإصدار 1.4 — After-hours Member Pass & Foundation

- شاشة دخول نهائية بكارت Glass عضوية وحقول Outlined مستوحاة من المرجع المرسل،
  مع تنفيذ Flutter أصلي وResponsive وليس صورة ثابتة.
- خلفيتان أصليتان من عالم FOMO Club بعد ساعات العمل: Portrait للموبايل وWide
  للويب والكمبيوتر، ويختار التطبيق المناسبة تلقائيًا.
- جمل Agency مرحة، Guest-list styling، وحركة إضاءة دقيقة.
- استرجاع كلمة المرور من داخل شاشة الدخول.
- Sonic Logo أصلي: نبضة قبول، مسح رقمي، Bass وShimmer قصير.
- تسجيل الدخول والتفعيل والصلاحيات.
- فصل Employee عن Pantry Crew وAdmin.
- إثبات عمل دورة الطلب والمخزون على بيانات تجريبية.

### الإصدار 2.0 — Fuel Station ✅

- ✅ منيو Firestore من 15 صنفًا بدل القائمة الثابتة.
- ✅ أقسام Hot، Cold، Water، Snacks، Biscuits وFOMO Specials.
- ✅ صورة Product أصلية ومحلية لكل صنف، مضغوطة للموبايل.
- ✅ تخصيص الحجم والسكر واللبن والحرارة والكمية والملاحظات.
- ✅ Cart قبل إرسال الطلب.
- ✅ My Usual، History وReorder.
- ✅ الطلب حسب المود: Focus، Exhausted وChilling.
- ✅ جدولة الطلب الصباحي مع تأكيد وجود الموظف.
- ✅ Signature Drinks: Purple Rush وGolden Hour وDeadline Defender.
- ✅ مخزون Ingredients مترابط؛ نفاد مكوّن يعطّل الأصناف المعتمدة عليه.
- ✅ إعادة تصميم Employee Home وPantry Queue بالكامل.
- ✅ Home Actions وBottom Navigation؛ Order وMy Usual يعملان، بينما Boost وOutside
  Run يوجهان بوضوح لإصدارهما الصحيح بدل تنفيذ ناقص.
- ✅ محرك الأولويات: VIP ثم Emergency ثم Scheduled ثم Standard.
- ✅ Emergency Override بضغط مطوّل وسبب إجباري وCooldown 30 دقيقة داخل التطبيق.

### الإصدار 2.1 — Ultra-Luxury Fuel Experience 🧪

- Palette مطابقة: Black `#000000`، Neon Magenta `#D90077` وElectric Blue
  `#005CFF`.
- Employee Home جديد: Greeting bar، Glass search، Category pills وCarousel أفقي.
- صور الأصناف تتداخل وتخرج أعلى الكروت باستخدام `Stack` و`Positioned`، مع
  انتقال `Hero` حقيقي لكل صنف.
- Item Detail كاملة بدل Bottom Sheet: صورة غامرة، Glass sheet، Pill selectors،
  Quantity، Pantry note وزر `INITIATE ORDER` من نمط `UltraNeonButton`.
- Floating custom bottom navigation بدل `NavigationBar` القياسي، مع Mission Bag
  dock مضيئة.
- Fallback محلي للكتالوج والمخزون عند فراغ Firestore، لذلك تظهر الصور من أول
  تشغيل حتى قبل Seed الـAdmin.
- Agency Specials الجديدة: `The 4:59 PM Apology Coffee`، `Brainstorming Juice`
  و`Make the Logo Bigger Espresso`.

بدأ الإصدار `3.0 Hospitality & VIP` داخل نفس المشروع من غير مرحلة وسيطة. يظل
ختم المرحلتين الثانية والثالثة كنسخة Production مرتبطًا بنجاح
`flutter analyze` و`flutter test` والمراجعة على موبايل أو Chrome.

### الإصدار 2.2 — Cinematic Agency Access 🧪

- شاشة الدخول الحالية نفسها أُعيد تصميمها؛ لم نضف Route أو تطبيقًا منفصلًا.
- الخلفية السوداء والـOrbs كانت معالجة 2.2 الأولى. في Patch 3.0 عادت صورة
  FOMO After-hours الأصلية، وأصبح الـBlur خفيفًا ومحليًا داخل الكارت والحقول.
- `PremiumGlassCard` رئيسية مستوحاة من عمق المرجع البنفسجي، مع حدود بيضاء
  شفافة وطبقات ضوء داخلية بهوية FOMO فقط.
- حقول Email وPassword كبسولات Frosted من دون Underline أو Material Card.
- زر `RESET` واستعراض كلمة المرور داخل كبسولة الـPassword نفسها.
- Staggered entrance للهوية والكارت والحقول والزر باستخدام Flutter فقط، مع
  تعطيل الحركة تلقائيًا عند تفعيل Reduce Motion.
- زر الدخول يستخدم `UltraNeonButton` الحالي وحركة الضغط المدمجة فيه.
- بقيت `_emailController` و`_passwordController` ودورة Firebase sign-in وreset
  و`AuthGate` كما هي من غير تغيير في نموذج الحسابات أو الصلاحيات.

كانت هذه النسخة Patch الإقفال البصري قبل `3.0`، وليست مرحلة وظيفية مستقلة.

### الإصدار 3.0 — Hospitality & VIP 🧪

- ✅ Guest Session Responsive من الموبايل أو Tablet.
- ✅ QR مؤقت حقيقي وكود بديل من 8 أحرف مع انتهاء تلقائي.
- ✅ اسم العميل واللغة والغرفة وعدد الضيوف والحساسيات.
- ✅ Boardroom Routing وPremium Serving عبر نفس Catalog والمخزون.
- ✅ Refill، Pre-arrival Orders وVIP Gold Queue.
- ✅ Pitch Win وCelebration Protocol في Lane مستقلة.
- ✅ Onboarding Package.
- ✅ Deep Focus مع No Knock وLeave Quietly.
- ✅ تبويب `HOST` للموظف وتبويب `Guests` للـPantry/Admin.
- ✅ `guest_sessions` Models وRepository وFirestore Rules وتحولات حالة محمية.
- 🧪 يحتاج `flutter pub get/analyze/test`، نشر Rules وتجربة الجهاز قبل الإقفال.

### الإصدار 3.1 — Living Experience & Private Stock 🧪

- ✅ إصلاح توافق دور `office_boy` القديم مع `pantry` في Firestore Rules، مع
  رسالة تشخيص مفهومة بدل عرض خطأ Firebase الخام.
- ✅ مخزون خاص بالـPantry/Admin فقط: 39 خامة ومستهلكًا، كمية ووحدة وحد إعادة
  طلب، حالات Healthy/Low/Out، بحث وفلاتر وتعديل سريع أو دقيق.
- ✅ الموظف لا يقرأ مجموعة `ingredients`؛ يصله فقط Availability آمنة على مستوى
  المنتج في `catalog`.
- ✅ توسيع المنيو إلى 30 صنفًا وإضافة Variants للسكر واللبن والتحميص والبراند
  والنكهة حسب الصنف.
- ✅ 8 صور أصلية محلية لـClub Shortcuts وService Protocols.
- ✅ Ambient motion وانتقالات Tab تحفظ الحالة وEntrance/Press micro-interactions
  مع احترام Reduce Motion.
- ✅ صوت Game Over أصلي ومحلي قبل تسجيل الخروج المقصود.
- ✅ تنبيهات Low/Out داخل Command Center؛ Push Notifications تظل ضمن 6.0.
- 🧪 يحتاج نشر Rules، Seed بحساب Admin، ثم `flutter analyze/test` وتجربة موبايل.

### الإصدار 4.0 — Outside Run 🧪

- ✅ شاشة Live/History مشتركة للموظف وPantry/Admin داخل نفس التطبيق.
- ✅ إنشاء طلب مطعم مع موعد إغلاق واختيار سريع لمدة 15/30/45/60 دقيقة.
- ✅ كل شخص يضيف أو يعدّل أو يحذف طلبه وسعره فقط قبل الموعد، بحد أقصى 50
  مشاركًا في الجولة.
- ✅ Cash / InstaPay وحالة Paid / Not Paid، مع صلاحية العضو على حالته وصلاحية
  المنظم/Admin للاستلام والمتابعة.
- ✅ التوصيل والضريبة والرسوم تُوزّع بنسبة Food Subtotal، والخصم يُوزّع على
  الإجمالي قبل الخصم، وكل القيم Integer Piasters.
- ✅ Largest Remainder ثابت بالـUID يوزّع كسور القروش من غير فقد أو زيادة، مع
  اختبارات Domain للحالات العادية وبواقي القروش والخصم غير الصالح.
- ✅ قفل ذري واحد يقرأ الجولة والمشاركين أولًا ثم يكتب كل الحصص والحساب
  المقفول معًا؛ أي تعارض يعيد Firestore المحاولة على أحدث بيانات.
- ✅ ملخص قابل للنسخ لكل شخص، وعدّاد مدفوعات، وتحويل تلقائي إلى Everyone Paid.
- ✅ `group_runs` و`participants` Models وRepository وFirestore Rules محمية؛
  ربط القائمة بوثيقة المشارك يستخدم `getAfter()` حتى يتم التغييران معًا.
- ✅ Loading وEmpty وPermission/Error states وResponsive UI وحركة تحترم Reduce
  Motion.
- ✅ تحديث README وSetup وملف الإصدار وتقرير مراجعة المراحل السابقة ورقم النسخة.
- 🧪 يلزم `flutter analyze/test`، نشر Rules وتجربة حسابين على جهاز قبل ختم
  Production؛ قائمة القبول في `RELEASE_4_0_AR.md`.

### الإصدار 5.0 — Culture Lab 🧪

- ✅ Send a Boost وإرسال قهوة أو سناك متاح من نفس `catalog` لزميل.
- ✅ Pantry Roulette يختار من المنضمين للجولة فقط، بحد أدنى عضوين وحد أقصى 20.
- ✅ Wishlist مع إنشاء فكرة وتصويت عضو واحد وأرشفة Admin.
- ✅ Daily Poll من ثلاثة اختيارات، Choose For Me وSecret Treat Drops.
- ✅ Weekly Agency Recap بإجماليات فقط ومن دون أسماء أو Leaderboard.
- ✅ Funny Presets: Make the Logo Bigger، Meeting Could Be an Email،
  4:59 PM Bribe وBrainstorming BS Mode.
- ✅ Creative SOS كـPreset مرح؛ لا يكتب `priority: emergency` ولا يتجاوز الـQueue.
- ✅ Sarcastic Barista داخل رحلة الموظف/الفريق فقط ولا يُضاف إلى Guest Sessions.
- ✅ Latecomer Tax كـEaster Egg قابل للتخطي، بلا تخزين مخالفة أو مبلغ أو عقوبة.
- ✅ Social Protocol وMidnight Protocol وTeam Bundles من 2 إلى 8 مستلمين.
- ✅ إحصاءات فريق خفيفة بإجماليات أسبوعية فقط، بلا ترتيب أو مقارنة أفراد.
- ✅ Caffeine Analytics شخصية من طلبات صاحب الحساب فقط، بصياغة Wellbeing بلا
  أهداف استهلاك أو مكافأة للإفراط.
- ✅ Models وRepository وResponsive UI وRules واختبارات Domain ووثائق تشغيل.
- 🧪 يلزم `flutter analyze/test`، نشر Rules وتجربة حسابين على جهاز قبل ختم
  Production؛ قائمة القبول في `RELEASE_5_0_AR.md`.

### الإصدار 5.1 — Arabic Funny Experience & Sounds 🧪

- ✅ ترجمة رحلة Culture Lab الظاهرة بالكامل إلى العربية المصرية الخفيفة؛ كانت
  RTL في 5.1، ثم ثبتت 6.1 الاتجاه البصري LTR عشان الواجهة ما تتقلبش.
- ✅ تضمين خط Cairo محليًا بأوزان 400 و500 و600 و700 و800 و900 وتطبيقه من الثيم المشترك؛
  لا يعتمد ظهور العربي على تنزيل Font وقت التشغيل.
- ✅ إخراج كل الـFunny Presets من الـDropdown إلى شريط واضح قابل للتمرير، مع
  فتح Composer والـPreset المختار جاهز تلقائيًا.
- ✅ 7 ساوندات أصلية ومحلية: Boost، Secret Drop، Choose For Me، Roulette،
  Sarcastic Barista، Latecomer Tax، وPoll/Wishlist vote.
- ✅ في النسخة النهائية 6.0 لا يوجد زر صوت ظاهر؛ الـHaptic والساوندات القصيرة
  تعمل تلقائيًا مع Variation خفيف، وفشلها لا يعطّل أي Action.
- ✅ Poll اليوم عربي ومصري ويتجهز تلقائيًا من الـBackend؛ الموظف والـAdmin لا
  يحتاجان نشره أو مزامنته من الواجهة.
- ✅ Creative SOS يظل Standard، وLatecomer Tax تظل بلا عقوبة، والـRecap بلا
  أسماء أو Ranking؛ لم تتغير الحدود الأمنية أو مسارات المراحل السابقة.
- 🧪 يلزم `flutter analyze/test` وتجربة موبايل/Chrome فعلية قبل ختم Production؛
  التفاصيل في `RELEASE_5_1_AR.md`.

### الإصدار 6.0 — Release Polish 🧪

- ✅ Push Notifications للطلب والـBoost والضيف وOutside Run، مع Route حسب الدور
  وتنظيف Tokens القديمة.
- ✅ Remote Config للنكات المصرية واللون والـFeature Flags من غير تعطيل أول Frame.
- ✅ Analytics مقفولة افتراضيًا من Android وiOS، وتقبل Events وParameters عامة
  ومحددة فقط؛ لا أسماء ولا إيميلات ولا محتوى طلبات.
- ✅ Daily Poll ودليل Culture والـWeekly Recap يعملون تلقائيًا من Cloud Functions؛
  لا توجد أدوات نشر/مزامنة في واجهة الموظف أو الـAdmin.
- ✅ رسائل الأعطال للمستخدم Dark ومختصرة، من غير Firebase/Firestore/Exception.
- ✅ App Icon وSplash سوداء/نيون، Android notification channel، iOS push
  entitlement وRelease signing hooks.
- ✅ اختبارات Node للخصوصية والقوالب اليومية، وقواعد Firestore تمنع Clients من
  كتابة Poll/Recap أو قراءة Notification tokens.
- 🧪 Package ID النهائي، مفاتيح توقيع Android، Apple Team/Profile، APK/AAB/IPA
  وتجربة الأجهزة تظل بوابات يملكها صاحب حسابات المتاجر؛ الدليل الكامل في
  `FINAL_RELEASE_GUIDE_AR.md`.

### الإصدار 6.1 — Layout + Admin Menu + Guest QR 🧪

- ✅ اتجاه بصري LTR ثابت لكل التطبيق؛ لا يوجد `TextDirection.rtl` داخل `lib/`.
- ✅ Bottom bars داخل SafeArea، بخانات مرنة وLabels لا تتزاحم على الموبايل.
- ✅ إعادة كتابة الرحلات الأساسية بمصري طبيعي، و«ركن الروقان» بدل الاسم الحرفي
  القديم.
- ✅ Admin يضيف ويعدّل Ingredients وCatalog items بالكامل من الواجهة من غير كود.
- ✅ صور الأصناف تدعم Asset أو HTTPS URL في Employee وAdmin وGuest.
- ✅ QR مؤقت يفتح Firebase Hosting من غير تنزيل التطبيق، مع Anonymous Auth وPass
  redemption على Callable Function.
- ✅ Guest order server validation يمنع تزوير أسماء وصور واختيارات أو طلب صنف
  غير متاح.
- ✅ Live Tracking موحّد بأربع مراحل للموظف والضيف، مع Last update ورقم أوردر.
- ✅ Firestore Rules للـGuest access وAdmin CRUD، وتسعة Backend tests و0 production
  dependency vulnerabilities.
- 🧪 يلزم `flutter pub get/analyze/test`، تفعيل Anonymous، نشر Hosting/Functions/
  Rules، ثم مسح QR مطبوع على Android وiPhone.

## كيف تتصل المراحل ببعضها؟

| الأساس المشترك | من يستخدمه |
| --- | --- |
| `users` والأدوار | كل الشاشات والـFeatures |
| `catalog` و`ingredients` | Fuel، Pantry وHospitality |
| `orders` وحالات الطلب | Employee، Pantry، VIP وHistory |
| `rooms` و`guest_sessions` | Hospitality وVIP |
| `group_runs` و`participants` | Outside Run |
| `culture_members` و`boosts` و`polls` و`wishlist` و`roulette_rounds` و`culture_recaps` | Culture Lab |
| Firebase Remote Config | تفعيل Features تدريجيًا وتغيير النكات واللون بلا كسر النسخة الحالية |

تكتب النسخة 2.0 كل الطلبات الجديدة في `orders`. أبقينا قواعد `pending_orders`
والـ`inventory` القديمة متوافقة للقراءة وخدمة أي مستندات Prototype موجودة، لكن
لا تعتمد عليها أي شاشة جديدة. بذلك لا نخسر بيانات قديمة ولا نخلط النموذجين.

قواعد الـQueue المقفولة هي: VIP Gold أولًا، ثم Emergency، ثم الاجتماعات
والطلبات المجدولة، ثم الطلبات العادية. Celebration له Queue مستقلة حتى لا
يعطّل الخدمة اليومية.

## قاعدة منع سقوط أي فكرة

لا تعتبر أي Feature منتهية إلا بعد اكتمال الست نقاط التالية:

1. UI للموظف أو المستخدم المستهدف.
2. شاشة الإدارة أو الـPantry المقابلة عند الحاجة.
3. Model وRepository ومكان التخزين في Firestore.
4. Security Rules واختبار الصلاحيات.
5. حالات Loading وEmpty وError وOffline الأساسية.
6. تحديث هذه الخريطة والـREADME ورقم النسخة وملف التسليم.

أي طلب جديد سنضيفه أولًا إلى الإصدار والـFeature المناسبين في هذا الملف، ثم
ننفذه. بهذه الطريقة لا تضيع الأفكار بين النسخ ولا تتحول المراحل إلى مشاريع
منفصلة لا تعرف تتكلم مع بعضها.
