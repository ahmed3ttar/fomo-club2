# تصدير FOMO Club بالطريقة العادية

الإصدار الحالي: `7.0.0+18`.

## Android على Windows

اتأكد مرة واحدة إن `flutter doctor` شايف Android SDK، وإنك موافق على الرخص عبر
`flutter doctor --android-licenses`. بعد كده افتح PowerShell داخل مجلد
`fomo_club` ونفّذ:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

ستجد ملف التثبيت هنا:

```text
build\app\outputs\flutter-apk\app-release.apk
```

المشروع لا يحتاج Hotfix أو سكربت خاص. تسليم 7.0 الخاص يحتوي
`android\key.properties` ومفتاح Release. البناء يتوقف برسالة واضحة لو الملفين
ناقصين، ولا يرجع أبدًا إلى مفتاح Debug.

لاستبدال نسخة مثبتة قديمة دون حذفها، يجب أن يكون التحديث موقّعًا بنفس المفتاح
الذي استُخدم للنسخة القديمة. بخلاف ذلك احذف النسخة القديمة أولًا ثم ثبّت APK
الجديد.

## Android App Bundle

عند الحاجة إلى AAB لاحقًا:

```powershell
flutter build appbundle --release
```

الناتج:

```text
build\app\outputs\bundle\release\app-release.aab
```

## iOS

السورس مهيأ باستخدام Swift Package Manager. بناء IPA يظل محتاجًا
إلى Mac وXcode وتوقيع Apple؛ لا يمكن تنفيذ توقيع Apple من Windows.

على الـMac، بعد اختيار Apple Team في Xcode وضبط Provisioning Profile المناسب:

```bash
flutter pub get
flutter build ipa --release --export-method ad-hoc
```

الناتج:

```text
build/ios/ipa/
```

نسخة Ad Hoc تعمل فقط على أجهزة iPhone المسجلة في حساب المطور المستخدم في
التوقيع.

ملحوظة مهمة: معرّفات Firebase الحالية هي
`com.example.fomo_pantry` للأندرويد و`com.example.fomoPantry` للـiOS. ما تغيّرش
أي واحد منهم داخل Gradle/Xcode لوحده؛ سجّل التطبيق بالمعرّف الجديد في Firebase
الأول ثم شغّل FlutterFire configuration، وإلا الاتصال وPush Notifications
هيتفصلوا.

## فحص اختياري قبل التسليم

```powershell
flutter analyze
flutter test
```

إعدادات Firebase والمعرفات الحالية محفوظة كما هي حتى لا ينفصل التطبيق عن
مشروع `fomo-pantry`.

راجع [RELEASE_7_0_FINAL_AR.md](RELEASE_7_0_FINAL_AR.md) لتفعيل الـQR الثابت،
نشر Firebase، ومتطلبات Android/iOS الإنتاجية.
