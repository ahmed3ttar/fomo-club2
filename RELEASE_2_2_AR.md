# FOMO Club 2.2 — Cinematic Agency Access

هذه النسخة تكمل نفس مشروع `2.1` ولا تنشئ تطبيقًا أو Firebase project جديدًا.
التعديل مركز على شاشة الدخول المطلوبة من المرجعين المرسلين، مع الحفاظ على
رحلة الحسابات والصلاحيات والمنيو والسلة والـPantry كما هي.

## ما تم تنفيذه

- خلفية `#000000` حقيقية من دون صورة ثابتة، مع Magenta وBlue ambient orbs
  تتحرك وتتنفس ببطء.
- Blur ديناميكي باستخدام `BackdropFilter`، و`RepaintBoundary` لعزل الخلفية.
- احترام إعداد Reduce Motion: تتوقف الخلفية وتظهر عناصر الدخول فورًا.
- كارت رئيسي من `PremiumGlassCard` بBlur `46`، Border أبيض شفاف وInner
  Magenta/Blue gradient.
- حقلا Email وPassword على هيئة كبسولات Frosted بالكامل ومن دون Underline.
- زر `RESET` وحالة إرساله وزر إظهار كلمة المرور داخل حقل Password نفسه.
- دخول متدرج للكارت والهوية والعنوان والحقول والزر.
- زر الدخول من `UltraNeonButton` الحالي، بما في ذلك Scale feedback عند الضغط.
- Responsive layout مع Scroll عند فتح لوحة المفاتيح أو على الشاشات القصيرة.

## ما لم يتغير

- `LoginScreen` هو نفس الـPublic widget الذي يفتحه `AuthGate`.
- `_emailController` و`_passwordController` ما زالا المصدرين نفسيهما.
- Firebase `signInWithEmailAndPassword` ورسائل الأخطاء وSonic entry كما هي.
- Password reset ما زال يستخدم `sendPasswordResetEmail` بالبريد المكتوب.
- لم تُضف أي مكتبة Animation أو UI جديدة.
- مشروع Firebase وقواعد Firestore والـbundle identifiers لم تتغير.

## المرجع البصري

- المرجع الأول: Capsule inputs وReset داخل Password field.
- المرجع الثاني: Heavy frosted glass card والتكوين السينمائي العمودي.
- تم أخذ التركيب والمعالجة الزجاجية فقط؛ الألوان والخلفية والهوية بقيت FOMO:
  Black `#000000`، Magenta `#D90077` وBlue `#005CFF`.

## التشغيل والتحقق النهائي

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

راجع شاشة الدخول في حالتين: شاشة موبايل قصيرة مع Keyboard مفتوحة، وشاشة
`393 × 852` من دون Keyboard. اختبر Login ناجحًا، Password خاطئًا، Reset ببريد
غير صحيح ثم ببريد صحيح، وزر إظهار كلمة المرور.

رقم النسخة: `2.2.0+8`.

بيئة التسليم الحالية لا تحتوي Flutter SDK، لذلك تحقق الـRuntime والصورة
النهائية مسجلان كـBlocked في `design-qa.md` إلى أن تُشغّل الأوامر السابقة.
