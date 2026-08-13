# مراجعة ترابط مراحل FOMO Club — النسخة 6.0

## الحكم النهائي

المراحل من 1.4 حتى 6.0 متصلة داخل نفس Flutter app، وتستخدم نفس هوية العضو ونفس
الأدوار ومشروع Firebase نفسه. الإضافات الجديدة لم تنسخ الـAuth أو الـCatalog أو
الـOrders في نماذج بديلة.

حالة **جاهز Production** تظل مرتبطة ببوابات تشغيل وتوقيع يملكها صاحب الحسابات؛
أما حالة المصدر ووصل المراحل فهي مكتملة كما هو موضح أدناه.

## ربط المراحل

| المرحلة | الرحلة المضافة | ما تعيد استخدامه | نقطة الربط الحالية |
| --- | --- | --- | --- |
| 1.4 Foundation | Login، activation، roles، FOMO identity | Firebase Auth و`users` | `AuthGate` يرسل كل دور للواجهة الصحيحة |
| 2.0/2.1 Fuel | Catalog، cart، modifiers، orders، history | `users` و`catalog` و`ingredients` | كل Checkout يكتب في `orders` |
| 2.2 Access polish | دخول سينمائي وحركة | نفس Auth controllers و`AuthGate` | لا Route أو Auth flow موازٍ |
| 3.0/3.1 Hospitality | Guest passes، VIP، rooms، stock | نفس Catalog والمخزون والـQueue | طلبات VIP تدخل `orders` بأولوية واضحة |
| 4.0 Outside Run | جولة جماعية وتقسيم الحساب | نفس العضو والدور | `group_runs` ومسار participants مستقلان وظيفيًا داخل نفس المشروع |
| 5.0/5.1 Culture Lab | Boost، Roulette، Wishlist، Poll، Recap | `users` و`catalog` و`orders` | Claim للـBoost ينشئ Order عاديًا ذريًا |
| 6.0 Release Polish | Push، Remote Config، privacy، stores | كل الوجهات السابقة | الإشعار يفتح الـFeature نفسها حسب الدور |

## مصادر الحقيقة المشتركة

| المصدر | المستهلكون | الضمان |
| --- | --- | --- |
| `users/{uid}` | كل المراحل | الدور والتفعيل في وثيقة واحدة، والعميل لا يرقي نفسه |
| `catalog` | Fuel، Hospitality، Culture | اختيار العنصر والسعر والتوفر من نفس الكتالوج |
| `ingredients` | Pantry/Admin | الكميات خاصة؛ الموظف يرى Availability على مستوى المنتج فقط |
| `orders` | Employee، Pantry، VIP، Boost | Queue واحدة وحالات موحدة |
| `guest_sessions` و`rooms` | Hospitality | بيانات الضيف لا تختلط بدليل Culture |
| `group_runs/.../participants` | Outside Run | كل عضو يعدل طلبه فقط، والقفل يعيد الحساب ذريًا |
| `culture_members` | Culture Lab | دليل صغير للحسابات النشطة فقط |
| `polls` و`culture_recaps` | Culture Lab | القراءة للعضو، والكتابة المجدولة من Backend فقط |
| `notification_tokens` | Cloud Functions | Write-only من العميل، ولا قراءة لبقية المستخدمين |

## مراجعة Culture Lab النهائية

- لا يوجد icon من نوع volume/mute/bell أو setting صوت ظاهر في `lib/`.
- الصوت يستدعى بعد الأفعال ذات الصلة فقط، ومحاط بمعالجة تمنع فشل الـAction.
- Poll اليوم لا ينشئه العميل؛ `prepareDailyCulture` يشغّل دورة يومية وفق توقيت
  القاهرة.
- الملخص الأسبوعي aggregate-only: لا أسماء ولا ترتيب ولا سجلات recap شخصية.
- Admin يظل قادرًا على إدارة الأدوار والكتالوج، لكنه لا يرى Publish/Sync
  تقنيًا داخل Culture Lab.
- Guest/VIP خارج Culture Lab، فلا تظهر له النكات أو المؤثرات الداخلية.
- Creative SOS يظل Standard ولا يصنع Emergency؛ Latecomer Tax مزحة قابلة
  للتخطي ولا تخزن عقوبة أو مبلغًا.

## مراجعة الخصوصية والأمان

| الخاصية | الضمان الموجود |
| --- | --- |
| Analytics | Off افتراضيًا، Event/parameter allowlist، بلا PII أو محتوى طلب |
| Push payloads | destination/status عامان فقط؛ بلا اسم أو إيميل أو note أو order lines |
| Logout | حذف ربط token بالحساب قبل `signOut` |
| Poll | UID document يفرض صوتًا واحدًا؛ الواجهة تعرض إجماليات بلا أسماء |
| Recap | Aggregates فقط، والـClient لا يكتب المستند |
| Stock | `ingredients` للـPantry/Admin فقط |
| Roles | أول Admin bootstrap يدوي مرة واحدة، ثم تغييرات الدور Admin-only |
| Errors | لا يتم عرض نص Firebase/Firestore أو `Exception.toString()` للمستخدم |

## مراجعة الـBackend

- `notifyPantryAboutOrder`
- `notifyMemberAboutOrderStatus`
- `notifyBoostRecipient`
- `notifyPantryAboutGuest`
- `notifyOutsideRunMembers`
- `prepareDailyCulture`
- `refreshWeeklyCultureRecap`

القوالب اليومية Deterministic في اليوم نفسه، وتدور بين سبعة أسئلة مصرية آمنة.
Remote Config يمكنه استبدال السؤال/الإجابات، وقيمة `AUTO` تعيد الاختيار للـBackend.

## ديون قديمة غير مستخدمة في الرحلة الجديدة

`pending_orders` و`inventory` ما زالا قواعد-compatible لحماية بيانات Prototype
قديمة، لكن النسخة الحالية لا تكتب إليهما. الاحتفاظ بهما مقصود لمنع فقد بيانات،
وليس وجود نموذجين نشطين.

## البوابات المتبقية خارج المصدر

- اختيار Package/Bundle ID نهائي قبل أول Store upload.
- إعادة توليد Firebase config للمعرف المعتمد.
- Flutter analyze/test والبناء على SDK فعلي.
- Android upload signing وPlay Console internal test.
- macOS/Xcode، Apple Team، APNs، Archive وTestFlight.
- Device QA بحسابين على Android وiPhone.

التنفيذ خطوة بخطوة في `FINAL_RELEASE_GUIDE_AR.md`.

