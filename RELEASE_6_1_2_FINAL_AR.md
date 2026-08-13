# FOMO Club 6.1.2 — النسخة النهائية النظيفة

رقم النسخة: `6.1.2+17`  
Flutter المستهدف: `3.44.x` stable

## ما تم تصحيحه

- دمج إصلاح اختبارات أسماء المنيو العربية داخل السورس نفسه؛ لا يوجد Hotfix
  منفصل.
- جعل أمر `flutter build apk --release` يُنتج APK قابلًا للتثبيت حتى عند عدم
  وجود `android/key.properties`، مع الاستمرار في استخدام المفتاح الخاص تلقائيًا
  إذا كان موجودًا.
- حذف بوابة التصدير القديمة التي كانت تطلب كلمة سر وتشغّل خطوات إضافية قبل
  البناء.
- تثبيت إصدارات الحزم المباشرة المستخدمة في `pubspec.yaml` لمنع تغيّرها
  تلقائيًا بين محاولات البناء.
- استبدال استخدامات Flutter القديمة `withOpacity` بالواجهة الحالية
  `withValues`، وتنظيف تحذيرات الحقول غير المستخدمة وصياغات الـlint المعروفة.
- الإبقاء على إعداد iOS الحديث عبر Swift Package Manager وإعدادات Firebase
  الحالية دون تغيير المعرفات أو فصل المشروع عن `fomo-pantry`.
- رفع رقم النسخة إلى `6.1.2+17` لتمييزها عن كل ZIP سابق.

## الأمر المطلوب على Windows

```powershell
flutter pub get
flutter build apk --release
```

الناتج:

```text
build\app\outputs\flutter-apk\app-release.apk
```

راجع [EXPORT_WITHOUT_STORES_AR.md](EXPORT_WITHOUT_STORES_AR.md) لباقي المسارات.
