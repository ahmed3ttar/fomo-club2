# حل رسالة Firestore Permission Denied

> هذا مرجع تشخيص قديم لنشر Rules فقط. تسليم 6.0 يحتاج Rules وIndexes وFunctions
> وRemote Config معًا؛ استخدم `FINAL_RELEASE_GUIDE_AR.md` للنشر النهائي.

الرسالة تعني أن تسجيل الدخول نجح، لكن قواعد Firestore المنشورة على مشروع
`fomo-pantry` رفضت الاستعلام. قواعد الإصدار 5.0 تسمح بقراءة Guest Operations
للحساب النشط الذي يحمل دور `pantry` أو `admin`، وتسمح لكل حساب نشط باستخدام
Outside Run وCulture Lab مع فصل صلاحية الشخص عن صلاحيات المنظم/Admin.

## النشر من Windows

1. افتح Terminal داخل مجلد المشروع.
2. ثبّت Firebase CLI مرة واحدة: `npm install -g firebase-tools`
3. سجّل الدخول: `firebase login`
4. شغّل: `deploy_firestore.bat`
5. أعد فتح التطبيق أو اضغط Refresh.

يمكن تنفيذ الأمر مباشرة بدل الملف:

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```

## تأكيد حساب Pantry/Admin

داخل Firebase Console افتح `Firestore Database → users → UID` للحساب الحالي
وتأكد من وجود القيم التالية بأنواعها الصحيحة:

- `active`: Boolean وقيمتها `true`
- `role`: String وقيمتها `pantry` أو `admin`

الإصدار 5.0 يقبل مؤقتًا القيم القديمة `office_boy` و`officeboy` حتى لا ينكسر
حساب Pantry قديم، لكن الأفضل تحويلها إلى القيمة الموحدة `pantry`.

## لو Outside Run يعرض Permission Denied

- تأكد أن حساب الموظف نفسه يملك `active: true` ودورًا صحيحًا من
  `employee` أو `pantry` أو `admin`.
- انشر ملف `firestore.rules` الموجود في هذه الحزمة؛ وجود شاشة 4.0 في التطبيق
  لا ينشر قواعد `group_runs` تلقائيًا.
- لا تنشئ participant يدويًا. إضافة/حذف طلب الشخص تغيّر مستند
  `group_runs/{runId}` ووثيقة `participants/{uid}` معًا، والقواعد تستخدم
  `getAfter()` لرفض أي كتابة منفردة تكسر القائمة.
- لا يحتاج Outside Run Composite Index جديدًا؛ `created_at` على المجموعتين
  يستخدم الـSingle-field index الافتراضي.

## لو Culture Lab يعرض Permission Denied أو لا يرى الزملاء

- انشر `firestore.rules` المرفق؛ وجود شاشة 5.0 لا ينشئ قواعد
  `culture_members` و`boosts` و`wishlist` و`polls` و`roulette_rounds` تلقائيًا.
- افتح Culture Lab مرة بحساب Admin بعد أن يسجّل كل عضو دخوله ويصبح
  `active: true`؛ الـAdmin يزامن الدليل المصغر ويجهز Poll اليوم.
- لا تنشئ Boost أو Order يدويًا. Claim يحدّث `boosts` وينشئ `orders` في
  Transaction واحدة، والقواعد تستخدم `getAfter()` لرفض أي نصف عملية.
- Poll vote وWishlist vote مربوطان بـAuth UID؛ تغيير مستند عضو آخر مرفوض.
- لا تحتاج Collections 5.0 إلى Composite Index جديد مع الاستعلامات الحالية.

لا تكتب `true` كنص. ولا تعدّل مستخدم Authentication بدل مستند `users`.

مراجع Firebase الرسمية:

- https://firebase.google.com/docs/firestore/security/get-started
- https://firebase.google.com/docs/firestore/security/rules-conditions
- https://firebase.google.com/docs/firestore/manage-data/transactions
- https://firebase.google.com/docs/cli
