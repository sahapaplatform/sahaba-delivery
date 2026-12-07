# مندوب سحابة (Sahaba delivery)

تطبيق المندوب: بيوصله عرض الطلب، بيستلم من التاجر بكود، بيوصّل للعميل بكود، وبيشوف أجرته وحسابه مع سحابة.

Flutter (Android + iOS) ونفس الكود بيبني ويب للمعاينة. الباك اند دالة `api` الواحدة في سوبابيز (`sahaba`)، ومفيش أي داتا ثابتة في التطبيق.

## Code layout

```
lib/
  main.dart                  بوتستراب بس: viewport، ترحيل التخزين، قراية التوكن، runApp.
  app/
    app.dart                 جذر التطبيق: بوابة الصلاحيات + التبديل بين التفعيل والشل.
    app_cubit.dart           AppCubit: الجلسة، الخروج، رسالة الشاشة.
    app_repo.dart            واجهة الجلسة + تنفيذها فوق Api.
    navigation.dart          navKey + الرجوع لشاشة التفعيل لما الجلسة تخلص.
    routes.dart              قايمة الشاشات: اسم + باني (ملف التنقل الوحيد).
    theme.dart               الثيم الوحيد (Material 3، Cairo، لون البراند).
  core/                      مشترك بين كل الفيتشرز.
    config/config.dart       عنوان الباك اند، منطقة الدوال، مدة النداء.
    network/api.dart         طبقة الاتصال: التوكن، تجديده، إعادة المحاولة بعد 401.
    network/api_error.dart   ApiError + تحويل الكود لرسالة عربي.
    constants/app_strings.dart  نصوص التطبيق، كل فيتشر ليه قسم.
    constants/api_errors.dart   كود خطأ الباك اند -> رسالة.
    theme/app_colors.dart    كل الألوان (ممنوع Color(0x...) في الشاشات).
    theme/app_text.dart      سلم مقاسات الخط والستايلات.
    theme/app_spacing.dart   المسافات والزوايا والمقاسات الثابتة.
    storage/secure_store.dart   التوكن في التخزين الآمن.
    realtime/realtime_feed.dart  جرس التحديث اللحظي (احتياطي، البول شغال).
    push/push_service.dart   فايربيز + قناة رنين العرض + تسجيل التوكن.
    permissions/permission_gate.dart  بوابة الإشعارات والموقع والبطارية.
    utils/format.dart        تنسيق التواريخ والأرقام.
    utils/links.dart         روابط الخرائط والتليفون وواتساب.
    widgets/                 ويدجت مستخدمة في أكتر من فيتشر: صندوق الكود، شارة الحالة،
                             الـAppBar الموحّد.
  features/<feature>/        فيتشر لكل شاشة/تدفق.
    presentation/            الشاشة والويدجت اللي بتستخدمها هي بس.
    state/                   Cubit + State (Equatable). كل نداء API من هنا.
    domain/                  واجهة البيانات + تنفيذها فوق Api (بتتحقن fake في الاختبار).
test/                        اختبارات الوحدة والـCubit، والـfakes في test/fakes/.
```

الفيتشرز: `activate`، `shell`، `home`، `order`، `wallet`، `account`، `history`، `support`.

> **مرحلة انتقالية:** `lib/screens/` وملفات `lib/api.dart` و`lib/theme.dart` و`lib/push.dart` و`lib/realtime.dart` و`lib/gate.dart` و`lib/secure_store.dart` و`lib/screens/otp_code.dart` هي دلوقتي إعادة تصدير للمكان الجديد، عشان الملفين اللي وكيل تاني شغال عليهم (`order_panel.dart` و`home.dart`) يفضلوا بيترجموا من غير ما يتلمسوا. بتتشال في الريباس مع المرحلة اللي بعدها.

## Rules for growth

- شاشة جديدة = فيتشر جديد: `features/<name>/presentation|state|domain` + سطر في `app/routes.dart`.
- ويدجت مستخدم في أكتر من فيتشر مكانه `core/widgets/`. المستخدم في فيتشر واحد يفضل جوه الفيتشر.
- نص مشترك في `core/constants/`، لون في `core/theme/app_colors.dart`، مسافة أو مقاس من `AppSpacing/AppSizes`.
  ممنوع `fontSize: 14` أو `Color(0x...)` جوه شاشة.
- الشاشة بترسم State بس. أي `Api.call` في `domain/` بتاع الفيتشر، والـCubit هو اللي بينده.
- طبقة الاتصال (`core/network`) متعرفش أي شاشة: اللي بيحصل لما الجلسة تخلص بيتنادى من `Api.onSignedOut` و`main` بيربطه.
- النصوص اللي جاية من السيرفر (رقم الدعم، اسم التاجر) بتتمرر باراميتر، مش بتتكتب في الكود.

## Build and deploy

```
flutter analyze --no-fatal-infos
flutter test
flutter build web --release --no-web-resources-cdn
```

- النشر على Firebase Hosting (`sahaba-cloud`) بيحصل أوتوماتيك من الـworkflow بعد ما الـCI ينجح على `main` (`firebase-web.yml`).
- مفيش APK ولا tag من غير طلب صريح من صاحب المشروع.
- Flutter في الـCI: 3.50.1.
