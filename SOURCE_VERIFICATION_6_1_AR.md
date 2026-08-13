# تقرير تحقق المصدر — FOMO Club 6.1.1 Corrected

تاريخ الفحص: 11 أغسطس 2026  
النسخة: `6.1.1+16`  
النطاق: الفحوصات التي تم تشغيلها فعلًا داخل بيئة التسليم.

## النتيجة المختصرة

المصدر اجتاز الفحوصات البنيوية والـBackend tests والـproduction dependency
audit الممكنة هنا. البيئة تحتوي Node.js `24.14.0` وJava 17، لكنها لا تحتوي
Flutter أو Dart أو ADB أو Xcode؛ لذلك لم يتم الادعاء ببناء APK/AAB/IPA أو تشغيل
Widget tests أو جهاز.

النسخة دي تلغي `6.1.0+15`: اتصلح خطأ الفاصلة بعد `loading`، واتضاف استيراد
`flutter/cupertino.dart` المطلوب لانتقالات iOS، واتضافت قواعد فحص تمنع رجوع
الخطأين في أي تغليف لاحق.

## الفحوصات المنفذة

| الفحص | النتيجة |
| --- | --- |
| `node tooling/source_sanity_check.mjs` | PASS |
| Dart/Rules lexical delimiter balance | PASS — 38 ملفًا في `lib/` و`test/` + Rules |
| Merge markers وstrings/block comments غير المقفولة | PASS |
| Assets المعلنة في `pubspec.yaml` | PASS |
| ملفات الأصول | 48 ملفًا: 11 Audio، 7 Fonts/License، 30 Image/Brand |
| JSON parse | PASS: Firebase، Remote Config، Indexes، Functions manifests |
| Local Dart imports + Markdown links/fences | PASS |
| LTR policy | PASS: `TextDirection.ltr` موجود ولا يوجد `TextDirection.rtl` في `lib/` |
| الاسم القديم «معمل المزاج» داخل `lib/` | PASS — غير موجود |
| Guest/Admin/Tracking files المطلوبة | PASS |
| Android wrapper + signing example + Web bootstrap | PASS |
| `node --check index.js guest.js privacy.js` | PASS |
| `npm run check` | PASS — 9/9 tests |
| `npm audit --omit=dev --audit-level=high` | PASS — 0 vulnerabilities |
| `bash -n verify_release.sh deploy_firestore.sh` | PASS |

## الاختبارات التسعة

1. Guest order يثق في اسم وصورة الـCatalog، مش القيم اللي جاية من المتصفح.
2. الصنف المقفول أو الناقص والاختيارات المختلقة يترفضوا.
3. حدود الكمية لكل Line وللأوردر مطبقة.
4. Guest session response لا يحتوي Host identity أو access code.
5. Notification data allowlist لا تحتوي identity fields.
6. أي notification destination غير معروف يرجع آمنًا إلى `orders`.
7. Status copy لا يسرب تفاصيل أوردر.
8. Weekly recap aggregate-only.
9. Daily Poll تلقائي وثابت وثلاثي الاختيارات.

## فحص الصلاحيات بالمصدر

- Catalog read: Active user أو Guest pass نشط.
- Catalog create/update/delete: Admin؛ Pantry update محدود بعلميّة availability.
- Ingredients read/update: Pantry/Admin؛ create/delete: Admin.
- Guest order read: نفس Anonymous UID ونفس Guest Session ومصدر `guest_qr`.
- Guest access: لا Client rules للقراءة أو الكتابة؛ Admin SDK فقط.
- Guest session document الكامل: غير مقروء للضيف؛ الرد العام من الـCallable
  مصفّى من Host identity وaccess code.
- Callable order validation: Available catalog item + allowlisted options + 1–10
  لكل Line + 50 إجمالي + Session/Access غير منتهيين.

## ما لم يُنفذ هنا

| البوابة | السبب والخطوة المطلوبة |
| --- | --- |
| `flutter pub get` | Flutter/Dart غير مثبتين؛ شغّل على Flutter stable المتوافق مع Dart 3.12.2 |
| `flutter analyze` | يتبع `flutter pub get` على محطة البناء |
| `flutter test` | يشمل `guest_pass_link_test.dart` واختبارات الدومين الحالية |
| Firestore emulator/deploy | يحتاج Firebase CLI وصلاحية المشروع الفعلي |
| Guest Hosting smoke test | فعّل Anonymous، ابنِ Web، انشر Hosting/Functions/Rules، ثم امسح QR |
| Android/iPhone acceptance | يحتاج جهازين وحساب Employee وحساب Pantry/Admin |
| Store artifacts | يحتاج Package/Bundle ID النهائي ومفاتيح التوقيع وحسابات المتاجر |

## أمر الإقفال على محطة Flutter

```bash
./verify_release.sh
flutter build web --release
firebase deploy --only firestore:rules,firestore:indexes,functions,remoteconfig,hosting
```

بعدها نفّذ مصفوفة QR/admin/device الموجودة في `FINAL_RELEASE_GUIDE_AR.md`.

## حكم التسليم

الحالة الدقيقة: **Ready for owner build, Firebase deployment and device
acceptance**. لا توجد نتيجة Build أو Device مزعومة من البيئة الحالية.
