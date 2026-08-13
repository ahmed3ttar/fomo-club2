# FOMO Club 6.1.1 — Patch التشغيل

استخدم النسخة `6.1.1+16` بدل `6.1.0+15`.

## اللي اتصلح

- خطأ `Expected ')'` في `auth_gate.dart`.
- خطأ `CupertinoPageTransitionsBuilder` في `app_theme.dart`.
- أخطاء `Required named parameter 'error'` و`InvalidType` الناتجة عن خطأ
  الـSyntax الأساسي.
- فحص التسليم بقى يلقط الخطأين قبل إنشاء أي ZIP جديد.

## التشغيل على Windows

بعد فك الملف، افتح PowerShell داخل مجلد `fomo_club` وشغّل:

```powershell
flutter clean
flutter pub get
flutter run -d chrome
```

لا تنقل أي سطر يدويًا من النسخة القديمة؛ استبدل المجلد كاملًا بالنسخة المصححة.
