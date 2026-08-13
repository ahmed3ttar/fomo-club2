# FOMO Club 3.1 — Living Experience & Private Stock

هذه النسخة تكمل نفس تطبيق ومشروع Firebase الخاصين بـ3.0. رقمها
`3.1.0+10`، ولا تغيّر Bundle IDs أو بيانات الاتصال الحالية.

## معنى Permission Denied وإصلاحه

الرسالة في Guest Desk تعني أن المستخدم مسجّل الدخول، لكن قواعد Firestore
المنشورة رفضت قراءة `guest_sessions`. كان التطبيق يفهم الأدوار القديمة
`office_boy` و`officeboy` كـPantry، بينما القواعد كانت تقبل `pantry` فقط.

قواعد 3.1 توحّد المسارين مؤقتًا وتعرض رسالة تشخيص مفهومة داخل التطبيق. الأفضل
تحويل الحساب القديم إلى `role: "pantry"`، ثم نشر القواعد الجديدة:

```powershell
firebase login
firebase use fomo-pantry
firebase deploy --only firestore:rules,firestore:indexes
```

يمكن على Windows تشغيل `deploy_firestore.bat` بدل الأمر الأخير. تعديل الملف
محليًا وحده لا يغيّر القواعد المنشورة على Firebase.

## المخزون والخصوصية

- مجموعة `ingredients` أصبحت للـPantry/Admin فقط.
- تحتوي 39 سجلًا موزعة على: القهوة، الشاي والأعشاب، السكر، الألبان،
  المستهلكات، التلاجة، Quick Bites وProduction.
- كل سجل يحتوي Quantity وUnit وReorder Level وحالة Healthy/Low/Out.
- Command Center يعرض عدادات وتنبيهات وفلاتر وبحثًا وأزرار زيادة/نقصان وتعديلًا
  دقيقًا للكمية وحد التنبيه.
- الموظف لا يقرأ الكمية أو الوحدة أو حد الطلب أو قائمة النواقص. عند نفاد خامة،
  ينشر حساب Pantry/Admin فقط `inventory_available` الآمنة على مستند الصنف في
  `catalog`، فيرى الموظف أن المنتج غير متاح من غير كشف تفاصيل المخزون.
- التنبيه في هذه النسخة داخل التطبيق. Push Notification الخارجي ما زال ضمن
  Release 6.0 ويحتاج Firebase Cloud Messaging وموافقة الإشعارات على الجهاز.

## المنيو والتخصيص

الكتالوج الآن 30 صنفًا، ويشمل Espresso وAmericano وTurkish وCappuccino وLatte
وFrench Coffee وNescafe، Black/Green/Mint Tea وHot Chocolate وAnise وChamomile،
Iced Coffee/Latte، Fresh Juice وLemon Mint، Energy Drinks، Cola، Mineral و
Sparkling Water، Cookies وNuts وProtein Bars وPopcorn وCroissant، بالإضافة إلى
FOMO Specials الحالية.

تظهر الخيارات المناسبة فقط لكل صنف: White/Brown/Stevia/Zero Sugar، Full Cream/
Skimmed/Oat/Almond Milk، تركي فاتح/غامق، Regular/Diet Cola، Red Bull/Monster،
وعصائر أو Croissant variants. الـVariant المختار يُحفظ داخل سطر الطلب ويظهر
في Production Brief.

## تحسين تجربة الاستخدام

- 8 صور أصلية ومحلية تعبّر عن Full Menu وMy Usual وHost a Guest وOutside Run
  وBoardroom وOnboarding وPitch Win وDeep Focus.
- خلفية Ambient متحركة بهدوء، وانتقال Fade/Slide بين التبويبات يحفظ حالة كل
  شاشة، وحركة دخول للكروت وPress feedback للعناصر القابلة للنقر.
- كل الحركة تحترم Reduce Motion.
- صورة Hospitality Hero وكروت البروتوكولات أصبحت Image-led بدل مساحات سوداء
  فارغة.
- تسجيل الخروج المقصود يشغّل Sting أصليًا قصيرًا شبيهًا بـGame Over ثم ينهي
  الجلسة. الصوت محلي، وتعذّر تشغيله لا يمنع الخروج.

## أول تشغيل بعد الترقية

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:rules,firestore:indexes
flutter run -d chrome
```

بعد نشر القواعد، ادخل بحساب Admin وافتح `Command Center → Catalog → RESTORE`
مرة واحدة. عملية الـSeed تحفظ الكميات أو حالات التفعيل الموجودة بالفعل، وتضيف
الأصناف والمخزون الجديدين الناقصين فقط.

## سيناريوهات القبول

1. حساب قديم بدور `office_boy` يفتح Guests وStock بعد نشر القواعد.
2. تحويله إلى `pantry` يبقي نفس الصلاحيات.
3. حساب Employee لا يستطيع قراءة `ingredients` حتى لو حاول مباشرة.
4. Pantry يعدّل كمية خامة إلى صفر؛ الصنف المرتبط يظهر Unavailable للموظف.
5. Low/Out counters والفلاتر تستجيب لحد Reorder Level.
6. الخيارات الجديدة تُحفظ في الطلب وتظهر في Queue.
7. Shortcuts وProtocols تعرض الصور على موبايل وWide، وReduce Motion يوقف الحركة.
8. Sign out يشغّل الصوت مرة ثم يعود لشاشة الدخول.

بيئة إعداد هذه الحزمة لا تحتوي Flutter/Dart SDK ولا بيانات دخول Firebase، لذلك
تمت مراجعة بنية Dart والأصول والـJSON/Rules محليًا، بينما يلزم تشغيل أوامر
Flutter والنشر أعلاه على جهاز المشروع قبل اعتبارها Production نهائية.

## مراجع رسمية

- https://firebase.google.com/docs/firestore/security/get-started
- https://firebase.google.com/docs/firestore/solutions/role-based-access
- https://firebase.google.com/docs/cli
- https://docs.flutter.dev/ui/animations
