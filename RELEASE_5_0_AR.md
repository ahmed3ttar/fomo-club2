# FOMO Club 5.0 — Culture Lab

> ملف أرشيفي. في النسخة النهائية 6.0 انتقلت مزامنة الدليل والـPoll والـRecap
> للـBackend، ولم تعد هناك خطوة نشر أو Sync داخل واجهة Employee/Admin. المرجع
> الحالي هو `RELEASE_6_0_FINAL_AR.md`.

هذه النسخة تدخل Culture Lab داخل **نفس التطبيق والمستودع ومشروع Firebase**
المستخدمين في المراحل السابقة. رقمها `5.0.0+12`، ولا تغيّر Bundle IDs أو
Firebase Options أو دورة تسجيل الدخول الحالية.

## ما تم تنفيذه

- شاشة Responsive واحدة بأربع مساحات: `PLAY` و`BOOSTS` و`IDEAS` و`PULSE`.
- مدخلان للموظف من Home: `Culture Lab` و`Send a Boost`، ومدخل للـPantry/Admin
  من قائمة `Club tools` في Command Center.
- Send a Boost من نفس أصناف `catalog` المتاحة، مع اختيار الزميل والتخصيص عند
  المطالبة ومدة صلاحية 24 ساعة وإمكانية الرفض بلا عقوبة.
- Secret Treat Drop يخفي اسم المرسل في الواجهة حتى المطالبة. هذه مفاجأة داخل
  التطبيق وليست سرية تشفيرية؛ المستلم طرف في مستند الـBoost نفسه.
- Social Protocol وMidnight Protocol وTeam Bundle لعدد 2–8 مستلمين. يُنشأ
  Boost مستقل لكل مستلم داخل Batch واحدة حتى يطالب كل شخص به منفردًا.
- Funny Presets: Make the Logo Bigger، Meeting Could Be an Email، 4:59 PM
  Bribe، Brainstorming BS Mode وCreative SOS.
- Creative SOS يظل نصًا مرحًا: Claim يكتب `priority: standard` و
  `emergency_reason: ''` ولا يدخل Emergency Override أو يتجاوز ترتيب الـQueue.
- Choose For Me يختار من الأصناف النشطة والمتاحة فقط، ثم يفتح نفس Item Detail
  ويستخدم نفس `OrderRepository` والـPantry Queue.
- Pantry Roulette لمدة عشر دقائق، 2–20 مشاركًا، مع اختيار الفائز من
  `participant_ids` فقط. الـHost أو Admin وحدهما يشغّلان الاختيار.
- Wishlist مشتركة بإنشاء فكرة، تصويت/سحب صوت، حد 200 مصوّت للفكرة، وأرشفة
  صاحب الفكرة أو Admin بدل الحذف الصامت.
- Daily Poll حتمي لليوم بثلاثة اختيارات، صوت واحد لكل UID قابل للتغيير أو
  المسح قبل الإغلاق.
- Weekly Agency Recap ينشره Admin ويخزن الإجماليات وعدد المشاركين فقط، من دون
  أسماء أو ترتيب أفراد أو Leaderboard.
- Personal Caffeine Check-in من طلبات صاحب الحساب وحده: Fuel moments، عناصر
  كافيين اليوم، مياه وأيام نشاط. اللغة تمنع الأهداف والـstreaks ومكافأة
  الإفراط، وتوصي بالماء أو الراحة عند الرقم المرتفع.
- Sarcastic Barista يظهر داخل تجربة الفريق فقط؛ Guest Sessions وGuest Passes
  لا تفتح Culture Lab ولا تقرأ Collections الخاصة بها.
- Latecomer Tax نافذة قابلة للتخطي ولا تحفظ مبلغًا أو مخالفة أو نقاطًا أو
  عقوبة في أي Collection.

## الربط مع المراحل السابقة

```text
users + Auth
   └── culture_members (UID + display name فقط)
catalog availability
   └── boosts / Choose For Me
boost claim transaction
   ├── boosts/{boostId} = redeemed
   └── orders/{orderId} = pending + standard + culture_boost
orders
   ├── Pantry Queue + History + cancellation workflow
   └── Personal Culture snapshot لصاحب الطلب فقط
```

لا توجد Queue أو Catalog أو حسابات موازية. طلب الـBoost يظهر في Command Center
بعلامة `CULTURE BOOST` ثم يمر بنفس الحالات:
`pending → preparing → on_the_way → served`.

## نموذج Firestore

```text
culture_members/{uid}
  user_id, display_name, updated_at

boosts/{boostId}
  sender_id, recipient_id, member_ids, item_id, preset, protocol
  status, is_secret, bundle_id, expires_at, order_id, timestamps

wishlist/{ideaId}
  title, note, category, creator_id, voter_ids, vote_count, status, timestamps

polls/{daily_YYYYMMDD}
  day_key, question, option_ids, option_labels, status, closes_at, timestamps
  └── votes/{uid}: user_id, option_id, timestamps

roulette_rounds/{roundId}
  host_id, participant_ids, participant_names, winner_id, status, timestamps

culture_recaps/{week_YYYYMMDD}
  boosts_sent, boosts_redeemed, wishlist_ideas, wishlist_votes
  polls, poll_votes, roulette_spins, participants, updated_by, updated_at
```

لا يلزم Composite Index جديد في 5.0. الاستعلامات الحالية تستخدم Document ID،
`arrayContains` أو Single-field range المفهرسة تلقائيًا.

## الصلاحيات والحماية

- كل قراءة أو كتابة في Culture Lab تتطلب حسابًا مسجلًا ونشطًا.
- `culture_members` ينسخ UID واسم العرض فقط؛ لا ينسخ الإيميل أو المكتب أو
  الدور أو بيانات المخزون. المزامنة الكاملة للـAdmin فقط.
- إنشاء Boost يثبت Auth UID كمرسل، يتحقق من مستلم نشط، ومن اسم/صورة الصنف
  وحالتي `is_active` و`inventory_available` في Catalog.
- Sender وRecipient وAdmin فقط يقرأون Boost؛ Recipient فقط يطالب أو يرفض.
- Claim يحدث داخل Transaction واحدة. قواعد `getAfter()` تربط Order الجديدة
  بالـBoost، وتعيد التحقق من Availability الحية، وتفرض Standard priority.
- كل عضو يضيف أو يسحب UID الخاص به فقط من Wishlist vote وPoll vote وRoulette.
- تغيير أسماء المشاركين الآخرين في Roulette مرفوض، والفائز يجب أن يكون UID
  موجودًا بالفعل في قائمة الجولة قبل Spin.
- إنشاء Poll ونشر Recap للـAdmin فقط. حذف السجلات للـAdmin فقط عند الحاجة.
- Field allowlists، أطوال النصوص، الحدود العددية وانتقالات الحالات موجودة في
  `firestore.rules`.

## الخصوصية وحدود كلمة «مجهول»

- واجهة Daily Poll لا تعرض أسماء المصوّتين، لكنها تستخدم UID كـDocument ID
  لمنع التصويت المتكرر. الحسابات النشطة تستطيع قراءة وثائق الأصوات وفق قواعد
  5.0، لذلك لا نصف التصويت بأنه مجهول تشفيريًا.
- Weekly Recap نفسه يخزن الإجماليات فقط؛ لا يحفظ قائمة أسماء أو تفاصيل
  استهلاك فردية.
- Personal check-in مبني على Stream الطلبات الشخصية التي لا يقرأها موظف آخر.
  Pantry/Admin يظلان قادرين على قراءة الطلبات لتشغيل الخدمة، كما في 2.0.

## أول تشغيل بعد الترقية

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:rules,firestore:indexes
flutter run -d chrome
```

بعد نشر القواعد، افتح Culture Lab مرة بحساب Admin. سيزامن التطبيق
`culture_members` ويُنشئ Poll اليوم إن لم يكن موجودًا. العمليتان آمنتان عند
تكرارهما ولا تحتاجان إنشاء Collections من Firebase Console.

يمكن تشغيل نفس بوابة Flutter المختصرة من:

```text
verify_release.sh
verify_release.bat
```

## سيناريو قبول كامل

1. جهّز حسابي Employee نشطين A وB وحساب Admin نشطًا.
2. افتح Culture Lab بالـAdmin، ثم تأكد أن A وB ظهرا في دليل المستلمين.
3. أرسل من A إلى B Boost عاديًا بصنف متاح؛ تأكد أن A لا يستطيع إرساله لنفسه.
4. افتح B، خصص الصنف ثم Claim. يجب أن يتحول Boost إلى Redeemed وأن يظهر طلب
   واحد `CULTURE BOOST` في Queue بأولوية Standard.
5. غيّر الصنف إلى unavailable قبل Claim لBoost ثانٍ؛ يجب أن تبقى المطالبة
   مرفوضة ولا يُنشأ نصف Order.
6. أرسل Team Bundle إلى عضوين، وتأكد أن لكل مستلم Boost منفصلًا وأن Claim عضو
   لا يغيّر حالة Boost العضو الآخر.
7. جرّب Creative SOS؛ تأكد من `priority=standard` وعدم وجود Emergency reason.
8. أنشئ Roulette من A، انضم من B، ثم Spin. يجب أن يكون الفائز A أو B فقط.
   جرّب Spin بعضو غير Host وترك الـHost للجولة؛ كلاهما يجب أن يُرفضا.
9. أضف Wishlist idea وصوّت من الحسابين، ثم اسحب صوتًا؛ يجب أن يساوي
   `vote_count` عدد `voter_ids` دائمًا.
10. صوّت في Poll من الحسابين، غيّر اختيار أحدهما ثم امسحه. تظهر النسب من دون
    أسماء في الواجهة، مع بقاء صوت واحد فقط لكل UID.
11. انشر Weekly Recap بالـAdmin وافتحه بحساب Employee؛ افحص أن مستند الـRecap
    يحتوي أرقامًا فقط ولا يحتوي أسماء أو قوائم UID.
12. افتح Personal Check-in من A ثم B؛ يجب أن يرى كل حساب أرقام طلباته هو فقط
    ولا يظهر أي Ranking.
13. افتح Guest Session وGuest QR وتأكد أن Culture Lab وSarcastic Barista لا
    يظهران ضمن رحلة الضيف.
14. جرّب Latecomer Tax ثم `SKIP · ZERO PENALTY`، وافحص أنه لا توجد كتابة جديدة
    أو مبلغ أو حالة عقوبة.
15. اختبر موبايل صغير وChrome Wide وReduce Motion وفقد الشبكة أثناء Claim
    والتصويت؛ يجب إظهار Error مفهومة من دون كتابة جزئية.

## حالة التحقق داخل الحزمة

تمت مراجعة مسارات الربط، بنية Dart، مراجع الأصول، ملفات JSON/YAML، وقواعد
Security Rules باستخدام parser Firebase الرسمي المتاح في بيئة الإعداد. كما
أضيفت اختبارات Domain للـpresets، مفاتيح اليوم/الأسبوع، Roulette، Secret Drop
والتحليل الشخصي.

بيئة إعداد هذه الحزمة لا تحتوي Flutter/Dart SDK ولا جلسة Firebase مصرحًا بها؛
لذلك تظل أوامر `flutter analyze` و`flutter test` ونشر القواعد وتجربة الحسابات
أعلاه بوابات تشغيل خارجية قبل ختم Production. التفاصيل الدقيقة في
`PHASE_AUDIT_5_0_AR.md`.

## مراجع رسمية

- https://firebase.google.com/docs/firestore/manage-data/transactions
- https://firebase.google.com/docs/firestore/security/rules-conditions
- https://firebase.google.com/docs/firestore/security/rules-query
- https://firebase.google.com/docs/firestore/query-data/indexing
- https://api.flutter.dev/flutter/widgets/MediaQuery/disableAnimationsOf.html
