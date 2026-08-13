# FOMO Club 2.1 — Ultra-Luxury Fuel Experience

هذه نسخة الإقفال البصري للمرحلة الثانية فوق نفس مشروع `2.0` وقاعدة Firebase
نفسها. لم تُحذف وظائف المنيو أو السلة أو الطلب أو التتبع أو الـPantry.

## سبب عدم ظهور الصور في بعض التجارب

الصور الخمس عشرة كانت موجودة داخل `assets/images/fuel/`، لكن الواجهة كانت تنتظر
مستندات `catalog` من Firestore. إذا كانت المجموعة فارغة أو لم يفتح Admin النسخة
لعمل Seed، يرجع الـProvider قائمة فارغة ولا يوجد Card لعرض أي صورة.

في 2.1 يظل Firestore هو المصدر الحي، لكن عند فراغه يستخدم التطبيق `FuelSeed`
والمخزون المحلي الافتراضي فورًا. بذلك تظهر المنتجات والصور من أول تشغيل، ثم
ينتقل التطبيق تلقائيًا إلى بيانات Firestore عند توفرها.

## Employee Home الجديدة

- Top bar زجاجية بها التحية وحالة Fuel System.
- Glass search وCategory pills.
- Carousel أفقي كبير من بطاقات `PremiumGlassCard`.
- كل صورة داخل `Hero` وموضوعة بـ`Positioned` فوق بداية الكارت؛ الصورة تكسر
  الحد العلوي فعليًا ولا تُرسم داخل حدود الكارت.
- Fuel Level بدل السعر، مع Agency copywriting.
- Mood Router وLive Missions وClub Shortcuts.
- Bottom navigation مخصصة وعائمة، مع Active orb خارج جسم البار.
- Mission Bag dock تظهر عند وجود عناصر في السلة.

## Item Detail الجديدة

- شاشة كاملة بانتقال Hero من نفس صورة الكارت.
- الصورة تغطي الجزء العلوي وتتداخل مع الـGlass sheet السفلي.
- Pill selectors للحجم والسكر واللبن ودرجة الحرارة حسب كل صنف.
- Quantity وPantry transmission note.
- زر `INITIATE ORDER` من `UltraNeonButton` يعيد `FuelOrderLine` كاملة إلى السلة.
- حالة Out of Stock ظاهرة والزر يتعطل من غير كسر رحلة التصفح.

## الهوية

- Pure Black: `#000000`.
- Neon Magenta: `#D90077`.
- Electric Blue: `#005CFF`.
- `PremiumGlassCard`: Blur + translucent border + gradient light falloff.
- `UltraNeonButton`: Magenta/Blue gradient + heavy dual glow + press feedback.

## التشغيل والتحقق

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

رقم النسخة: `2.1.0+7`.

بعد نجاح الأوامر ومراجعة Home وDetail بصريًا، تعتبر Phase 2 مقفولة رسميًا ويبدأ
تنفيذ `Hospitality & VIP 3.0` مباشرة.
