/// نصوص التطبيق في مكان واحد. كل فيتشر ليه قسم، والنقل بيتم قسم قسم
/// (نفس تنظيم app_strings في الأدمن). النصوص اللي بتعتمد على داتا من السيرفر
/// بتتبني بدوال هنا، مش بتتكتب جوه الشاشة.
library;

// ===== app =====
const kAppName = 'مندوب سحابة';
const kSessionEnded =
    'الجلسة انتهت (كود الدخول اتغير أو المدة خلصت)، سجّل الدخول تاني';

// أسباب رفض الجلسة (reason اللي بيجي من السيرفر جانب UNAUTHENTICATED).
// الرسالة العامة فوق بتفضل زي ما هي لو السبب مش معروف أو مش موجود.
const kSessionExpiredBody =
    'جلسة الدخول خلصت. اعمل كود جديد من «نسيت الكود؟» أو كلّم الدعم، وبعدها سجّل الدخول.';
const kSessionCodeRotated =
    'اتعمل كود دخول جديد لحسابك، فالجلسة القديمة اتقفلت. سجّل الدخول بالكود الجديد.';
const kSessionCourierInactive =
    'حسابك موقوف حاليًا. كلّم الدعم عشان يفعّلوه تاني.';
const kSessionInvalid =
    'الجلسة مش صالحة على الجهاز ده. سجّل الدخول تاني بكودك.';

/// قرار صاحب المشروع (صف 64e38842): جهاز واحد بس لكل حساب مندوب. الدخول من
/// جهاز تاني بيقفل الجلسة القديمة، والجهاز القديم لازم يقول للمندوب السبب.
const kSessionReplaced =
    'الحساب اتفتح على جهاز تاني، فالجلسة دي اتقفلت. سجّل دخول تاني لو الجهاز ده هو اللي هتشتغل عليه.';

// ===== أخطاء الاتصال =====
const kUnknownError = 'حصلت مشكلة، جرّب تاني';
const kNoConnection = 'مفيش اتصال بالإنترنت';

// ===== عام =====
const kOk = 'تمام';
const kCancel = 'لأ';
const kRetry = 'حاول تاني';

/// زرار جنب «حاول تاني» لما إذن الموقع يبقى مقفول نهائيًا من النظام.
const kOpenSettings = 'افتح الإعدادات';
const kConnecting = 'بنتأكد من حسابك…';

/// الشاشة شغالة على آخر بيانات محفوظة على الجهاز.
const kUpdating = 'بيتحدّث…';
const kCachedNotice = 'دي آخر بيانات محفوظة على الجهاز، وبيتحدّث دلوقتي';

/// الأكشن مقفول لحد أول رد حي (مش بنبعت قبول/تسليم على بيانات قديمة).
const kActionsLocked = 'الأزرار مقفولة لحد ما يوصل تحديث من السيرفر';
const kLoadingFailed = 'مقدرناش نحمّل البيانات';

// ===== التفعيل =====
const kActivateTitle = 'تفعيل حساب المندوب';
const kActivateSubtitle = 'اكتب رقم تليفونك والكود اللي الدعم إدّاهولك';
const kPhoneLabel = 'رقم التليفون';
const kActivateBtn = 'تفعيل';
const kForgotCodeBtn = 'نسيت الكود؟ ابعتلي كود جديد على الإيميل';

// ===== حقل الكود (صندوق لكل رقم) =====
/// اسم الحقل الحقيقي اللي بيسمعه قارئ الشاشة (كود التفعيل في شاشة الدخول).
const kOtpFieldLabel = 'كود التفعيل';

/// اللي بيتقال للصندوق الفاضي.
const kOtpDigitEmpty = 'فاضي';

/// اسم كل صندوق بالترتيب. ٦ أسماء كفاية لأي طول مستخدم في التطبيق.
const kOtpDigitLabels = [
  'الرقم الأول',
  'الرقم التاني',
  'الرقم التالت',
  'الرقم الرابع',
  'الرقم الخامس',
  'الرقم السادس',
];

/// اسم الصندوق رقم [i] (يبدأ من صفر)، ولأي طول أكبر من ٦ بيرجع «الرقم ٧» وهكذا.
String otpDigitLabel(int i) =>
    i < kOtpDigitLabels.length ? kOtpDigitLabels[i] : 'الرقم ${i + 1}';
const kPhoneFirst = 'اكتب رقم تليفونك الأول';
const kCodeSentToEmail =
    'لو الرقم مسجّل وعليه إيميل، هيوصلك كود جديد على الإيميل';
const kTooManyTries = 'محاولات كتير، جرّب بعد شوية';
const kPhoneOrCodeWrong = 'رقم التليفون أو الكود غلط';

// ===== الدعم =====
const kSupportTitle = 'الدعم';
const kTalkToSupport = 'كلّم الدعم';
const kSupportWhatsapp = 'واتساب مع الدعم';
const kSupportNumberMissing = 'رقم الدعم مش متسجّل';
const kOrderProblem = 'مشكلة في الطلب';
const kOrderProblemSub = 'الدعم يتبلّغ ويتصرف';
const kNoCurrentOrder = 'مفيش طلب حالي';
const kCustomerNoAnswer = 'العميل مبيردش / رفض الاستلام';
const kWaitingSupportApproval = 'مستني موافقة الدعم';
const kSendFailToSupport = 'تبعت طلب فشل للدعم';
const kAfterPickupOnly = 'بعد ما تستلم الطلب من التاجر';
const kWhatsappNotOpened = 'واتساب مفتحش';
const kSupportNumberIs = 'كلّم الدعم على الرقم';

/// مرجع الطلب في النص: "طلب #4242".
String orderRef(Object? number) => 'طلب #${number ?? ''}';

// ===== سجل الطلبات =====
const kHistoryFailed = 'مقدرناش نحمّل الطلبات';
const kHistoryEmpty = 'مفيش طلبات سابقة';
const kHistoryMore = 'عرض المزيد';
const kHistoryDelivered = 'تم التوصيل';
const kHistoryFailedAfterPickup = 'فشل وارتجع';
const kHistoryFailedBeforePickup = 'فشل قبل الاستلام';
const kHistoryCancelled = 'اتلغى';
const kHistoryClosed = 'اتقفل';
const kHistoryPay = 'أجرك';
const kHistoryOrderFee = 'رسوم الأوردر';
const kHistoryPickupFee = 'رسوم الاستلام';
const kHistoryPickupDistance = 'مسافة الاستلام';
const kHistoryDeliveryFee = 'رسوم التوصيل';
const kHistoryDeliveryDistance = 'مسافة التوصيل';
const kHistoryReturnDistance = 'مسافة الإرجاع';
const kHistoryAcceptedAt = 'قبلت الطلب';
const kHistoryArrivedStoreAt = 'وصلت للتاجر';
const kHistoryPickedUpAt = 'استلمت الطلب';
const kHistoryArrivedCustomerAt = 'وصلت للعميل';
const kHistoryClosedAt = 'انتهى الطلب';
const kHistoryOrderNumber = 'رقم الطلب';
const kHistoryPayment = 'الدفع';
const kPaymentCash = 'كاش';
const kPaymentPaid = 'مدفوع';

/// عنوان تفاصيل الطلب: "طلب رقم 4242".
String orderNumberRef(Object? number) => 'طلب رقم ${number ?? ''}';

// ===== الطلب =====
const kCodeLocked = 'الكود اتقفل، كلّم الدعم';
const kTooManyTriesSupport = 'محاولات كتير، كلّم الدعم';
const kCodeWrong = 'الكود غلط';
const kReturnDone = 'تم الإرجاع. فلوس الطلب اتسجلت';
const kFailQuestion = 'العميل مبيردش أو رفض الاستلام؟';
const kFailBody = 'هتبعت طلب فشل للدعم. الطلب مش بيتقفل غير لما الدعم يوافق.';
const kFailYes = 'أيوه، ابعت للدعم';
const kFailReasonTitle = 'سبب الفشل';
// أسماء الأسباب اللي السيرفر بيقبلها (fail_reason.ts). المفتاح هو اللي بيتبعت،
// والنص هو اللي المندوب بيشوفه — القايمة مغلقة، فأي سبب جديد لازم يتضاف هنا وفي السيرفر.
const kFailReasonLabels = <String, String>{
  'customer_no_answer': 'العميل مبيردش',
  'customer_refused': 'العميل رفض الاستلام',
  'wrong_address': 'العنوان غلط',
  'store_closed': 'المتجر مقفول',
  'store_problem': 'مشكلة عند المتجر',
  'other': 'سبب تاني',
};
const kFailSent = 'الطلب اتبعت للدعم. استنى الموافقة.';

/// السيرفر رفض الفشل من غير سبب مقبول (نسخة قديمة من التطبيق أو سبب مش في القايمة):
/// بنعيد اختيار السبب بدل ما المندوب يفضل واقف من غير تفسير.
const kFailReasonRequired = 'السيرفر ماقبلش سبب الفشل — اختار السبب تاني';

/// الطلب مش في حالة تسمح بالفشل (اتسلّم/اتلغى): الشاشة بتتحدّث والرسالة واضحة.
const kFailNotAllowed = 'الطلب مش قابل للفشل دلوقتي — حدّثنا الشاشة، شوف حالته';
const kProblemTitle = 'إبلاغ الدعم بمشكلة';
const kProblemHint = 'اكتب المشكلة (مقفول، مش جاهز...)';
const kProblemCancel = 'إلغاء';
const kProblemSend = 'إبلاغ الدعم';
const kProblemSent = 'الدعم اتبلّغ';
const kItemsReview = 'تفاصيل الطلب (راجعها مع التاجر)';
const kItemsTitle = 'تفاصيل الطلب';
const kReturnCode = 'كود الإرجاع';
const kReturnConfirmBtn = 'تأكيد الإرجاع';
const kGoToStore = 'روح للتاجر';
const kCallStore = 'كلّم التاجر';
const kNoPayStore = 'متدفعش للتاجر';
const kStoreAmountUnknown = 'مش قادر أحدد مبلغ التاجر — كلّم الدعم';
const kOrderReady = 'الطلب جاهز، اطلع استلمه';
const kOrderPreparing = 'التاجر لسه بيجهّز الطلب';
const kStoreLocation = 'موقع التاجر';
const kPickupCode = 'كود الاستلام';
const kPickedUpBtn = 'استلمت الطلب';
const kNothingToCollect = 'متحصّلش من العميل (مدفوع أونلاين)';
const kCustomerLocation = 'موقع العميل';
const kCallCustomer = 'كلّم العميل';
const kDeliveryCode = 'كود التسليم';
const kDeliveredBtn = 'تم التسليم';
const kFailPending = 'مستني موافقة الدعم على الفشل';
const kFailRejected = 'الدعم رفض الفشل. كمّل التوصيل';
const kOrderFailed = 'الطلب فشل. رجّعه للتاجر';
const kFailedOrder = 'طلب فاشل';
const kStepPickup = 'استلام';
const kStepDelivery = 'توصيل';
const kYourPay = 'أجرك';
const kPayPickup = 'الاستلام';
const kPayPickupDistance = 'مسافة الاستلام';
const kPayDeliveryDistance = 'مسافة التسليم';
const kPayDelivery = 'التسليم';
const kYourExpectedPay = 'أجرك المتوقع';

/// "الكود غلط (باقي ٣ محاولات)".
String codeWrongLeft(Object? left) => 'الكود غلط (باقي ${left ?? ''} محاولات)';

/// "ادفع للتاجر ١٠٠ ج".
String payStoreInfo(String amount) => 'ادفع للتاجر $amount';

/// "تم التسليم. أجرك: ٤٧ ج".
String deliveredInfo(String fee) => 'تم التسليم. أجرك: $fee';

/// "+٢ أصناف تانية (اضغط)".
String moreItems(int n) => '+$n أصناف تانية (اضغط)';

/// "استلم من التاجر: مطعم الشام".
String pickFromStore(String name) => 'استلم من التاجر: $name';

/// "ادفع للتاجر: ١٠٠ ج".
String payStoreAmount(String amount) => 'ادفع للتاجر: $amount';

/// "وصّل لـ: أحمد".
String deliverTo(String name) => 'وصّل لـ: $name';

/// "اتسلّم للمتجر: ١٠٠ ج".
///
/// الـAPI بيرجّع `paid_to_store_amount` بالسالب (اتجاه الخصم في دفتر العهدة)،
/// فالقيمة بتتعرض مطلقة والكلام بيوصف اللي حصل.
String paidToStore(String amount) => 'اتسلّم للمتجر: $amount';

/// "حصّل من العميل: ١٢٥ ج".
String collectCash(String amount) => 'حصّل من العميل: $amount';

/// "التاجر: مطعم الشام".
String storeNameLine(String name) => 'التاجر: $name';

/// "التاجر رجّعلك ٤٠ ج من ١٠٠ ج".
String storeRefunded(String back, String paid) =>
    'التاجر رجّعلك $back من $paid';

/// "خد فلوسك من التاجر: ١٠٠ ج".
String takeMoneyFromStore(String amount) => 'خد فلوسك من التاجر: $amount';

/// سطر مسافة بسعرها: "مسافة الاستلام: ٢ كم بسعر ٢ ج/كم = ٤ ج".
String payDistanceLine(String label, String km, String rate, String amount) =>
    '$label: $km كم بسعر $rate ج/كم = $amount';

/// "الاستلام: ٥ ج" / "التسليم: ٢٨ ج".
String payLine(String label, String amount) => '$label: $amount';

/// "إجمالي أجرك: ٤٧ ج".
String payTotalLine(String amount) => 'إجمالي أجرك: $amount';

/// أجزاء عنوان العميل.
String landmarkLine(String v) => 'علامة: $v';
String buildingLine(String v) => 'عمارة $v';
String floorLine(String v) => 'دور $v';
String apartmentLine(String v) => 'شقة $v';
String notesLine(String v) => 'ملاحظات: $v';

// ===== الرئيسية والشل =====
const kTabHome = 'الرئيسية';
const kTabWallet = 'المحفظة';
const kTabAccount = 'حسابي';
const kHeadOffer = 'عرض طلب';
const kHeadWallet = 'حسابك مع سحابة';
const kHeadHistory = 'طلباتك السابقة';
const kHeadAccount = 'حسابي';
const kNoOrdersNow = 'مفيش طلبات دلوقتي';
const kAvailable = 'متاح';
const kNotAvailable = 'مش متاح';
const kCannotChangeStateWithOrder = 'مينفعش تغيّر حالتك وانت معاك طلب';
// شريط المديونية: الحقلين جايين من السيرفر (debt_warning / debt_blocked)، مش محسوبين هنا.
const kDebtWarning = 'رصيدك مديون أكتر من ٣٠٠ جنيه — ورّد قبل ما توصل لـ٥٠٠.';
const kDebtBlocked =
    'رصيدك مديون أكتر من ٥٠٠ جنيه — ورّد عشان تستلم طلبات جديدة.';
const kDebtBlockedEmpty = 'مش هيوصلك طلبات جديدة لحد ما تسدد المديونية.';
// الوصول للمكان: الشاشة بتقول للمندوب ليه الاستلام/التسليم مقفول، وإيه اللي يعمله.
const kArrivalStoreHint =
    'لسه مسجلناش وصولك للمتجر. لو انت عند التاجر: فعّل إذن الموقع واضغط «حدّث موقعي».';
const kArrivalCustomerHint =
    'لسه مسجلناش وصولك للعميل. لو انت عند العميل: فعّل إذن الموقع واضغط «حدّث موقعي».';
const kRefreshLocation = 'حدّث موقعي';

/// بيتقال لما المندوب يدوس «حدّث موقعي» والكيوبت مشغول في دورة موقع شغالة.
const kSendingLocationNow = 'بنبعت موقعك دلوقتي، استنى لحظة';
const kLocationNeededForArrival =
    'مفيش قراية موقع، فمقدرناش نسجّل وصولك. فعّل إذن الموقع (GPS) وجرّب تاني.';

/// السيرفر رفض النقطة (سرعة مش معقولة أو دقة وحشة). الرفض مش نجاح: المندوب لازم
/// يعرف إن موقعه مااتسجلش، والتطبيق يعيد المحاولة بدل ما يسيبه فاكر إنه اتسجل.
const kLocationRejected = 'موقعك مش دقيق، جرّب تاني بعد شوية';

/// دورة الموقع فشلت من غير ما السيرفر يرد: مفيش قراية GPS أو الشبكة وقعت.
/// لازم المندوب يشوف إن موقعه واقف، مش يفضل فاكر إنه بيتسجل.
const kLocationStopped =
    'الموقع واقف — مش بنقدر نسجّل مكانك. اتأكد من إذن الموقع والـGPS.';

/// قراية الموقع موجودة بس ضعيفة (دقة أضعف من حد السيرفر أو وقتها قديم):
/// مش بنبعتها أصلاً عشان ماتترفضش، والمندوب لازم يعرف إن موقعه مش بيتسجل.
const kLocationWeak =
    'إشارة الموقع ضعيفة، الموقع مش بيتسجل دلوقتي. جرّب في مكان مفتوح';
const kStoreAmountUnknownReason =
    'المبلغ اللي هتدفعه للتاجر لسه مش محدد، فالاستلام مقفول — كلّم الدعم.';
const kLocationBanner =
    'انت متاح، بس الموقع مش شغال — مش هيوصلك طلبات لحد ما تفعّل إذن الموقع.';

/// نفس الشريط لما الإذن شغال والقراية نفسها هي المشكلة (إشارة ضعيفة أو مفيش
/// قراية خالص). النص القديم كان بيقول «فعّل إذن الموقع» على طول، وده كان بيضلّل
/// مندوب إذنه مفتوح وقرايته هي الضعيفة.
const kLocationWeakBanner =
    'انت متاح، بس الموقع مش بيتسجل — اتأكد من إذن الموقع أو جرّب في مكان مفتوح.';
const kAvailableNoLocation =
    'سجلناك متاح، بس الموقع مش شغال — مش هيوصلك طلبات لحد ما تفعّل إذن الموقع.';

/// السيرفر مردش/رفض كتابة حالة الاستلام: السويتش بيرجع لحاله الصح والمندوب
/// لازم يعرف إن الضغطة ماتحفظتش.
const kAvailableFailed = 'مقدرناش نحفظ حالة الاستلام، جرّب تاني.';
const kSupportTooltip = 'الدعم';
const kLogout = 'تسجيل الخروج';
const kLogoutQuestion = 'تسجيل الخروج؟';
const kLogoutYes = 'خروج';

/// "رقم المندوب: #12".
String courierNumberLine(Object? n) => 'رقم المندوب: #${n ?? ''}';

// ===== عرض الطلب =====
const kAccept = 'قبول';
const kDecline = 'رفض';
const kFromStore = 'من التاجر';
const kDeliveryDistance = 'مسافة التوصيل';
const kOrderTotal = 'إجمالي الطلب';

/// "طلب جديد #4242".
String newOfferRef(Object? n) => 'طلب جديد #${n ?? ''}';

/// "من التاجر: مطعم الشام".
String fromStoreLine(String name) => '$kFromStore: $name';

/// "مسافة التوصيل: 5 كم"، أو "مسافة التوصيل: مش متاح" لو السيرفر مبعتش الرقم.
///
/// قبل كده كانت بتطبع "- كم" لما الرقم ييجي null، وده بيبان كأنه قيمة.
String deliveryDistanceLine(Object? km) {
  final v = km?.toString().trim() ?? '';
  if (v.isEmpty || v == 'null') return '$kDeliveryDistance: $kNotAvailable';
  return '$kDeliveryDistance: $v كم';
}

/// "إجمالي الطلب: 125 ج · كاش".
String orderTotalLine(String amount, String method) =>
    '$kOrderTotal: $amount · $method';

/// "أجرك المتوقع: من 20 ج" — أقل مبلغ مضمون للمندوب على العرض
/// (السيرفر بيبعته في offer.pay_floor.floor_total). المبلغ بييجي جاهز من money().
String yourPayLine(String amount) => '$kYourExpectedPay: من $amount';

// ===== المحفظة =====
const kWalletOrderMoney = 'فلوس الطلب';
const kWalletSahabaFee = 'رسوم سحابة';
const kWalletYourPay = 'أجرك';
const kWalletSettled = 'متصفّي';

/// "معاك لسحابة 20 ج" / "سحابة مدينة لك 20 ج".
String walletYouOwe(String amount) => 'معاك لسحابة $amount';
String walletOwesYou(String amount) => 'سحابة مدينة لك $amount';

/// "الصافي: ...".
String walletNet(String line) => 'الصافي: $line';

/// سطر الحسبة تحت الصناديق: بيوضّح إشارة الأجر عشان المندوب يجمع بنفسه ويطلع على الصافي.
const kWalletNetFormula =
    'الصافي = $kWalletOrderMoney + $kWalletSahabaFee + $kWalletYourPay';

/// "مكونات أجر آخر 5 طلبات" (ومفرد لو طلب واحد).
String payPartsTitle(Object? n) {
  final x = int.tryParse('${n ?? ''}');
  if (x == 1) return 'مكونات أجر آخر طلب';
  return 'مكونات أجر آخر ${n ?? ''} طلبات';
}

const kPayPartsTotal = 'الإجمالي';
const kPayPartsOrderFee = 'أجر الطلب';
const kPayPartsReturnDistance = 'مسافة الرجوع';

// ===== خدمة الموقع في الخلفية (أندرويد) =====
const kKeepAliveWithOrder = 'في طلب شغال، الموقع شغال';
const kKeepAliveAvailable = 'متاح لاستلام الطلبات';
