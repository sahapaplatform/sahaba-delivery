import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/location/location_service.dart';
import '../../../core/network/api.dart';
import '../../../core/network/api_error.dart';
import '../../../core/push/push_service.dart';
import '../../../core/realtime/realtime_feed.dart';
import '../../../core/storage/me_cache.dart';
import '../../../core/storage/pay_store.dart';
import '../domain/courier_repo.dart';

/// حالة الرئيسية: رد السيرفر، العلم اللي بيتعاد رسمه كل ثانية (العداد)، والتحذيرات.
class HomeState extends Equatable {
  const HomeState({
    this.me,
    this.loading = false,
    this.error,
    this.locWarn = false,
    this.locDenied = false,
    this.busy = false,
    this.skew = Duration.zero,
    this.tick = 0,
    this.toast,
    this.stale = false,
    this.pendingAvailable,
  });

  /// رد courier/me كامل.
  final Map<String, dynamic>? me;
  final bool loading;
  final String? error;

  /// متاح على السيرفر بس الموقع مش شغال: بنفضل متاح ونحذّر بدل ما نصفّر الحالة.
  final bool locWarn;

  /// إذن الموقع مقفول نهائيًا من النظام (deniedForever): مفيش دايلوج إذن هيظهر
  /// تاني، فإعادة المحاولة لوحدها مش هتصلّح حاجة والمندوب لازم يفتح الإعدادات.
  final bool locDenied;
  final bool busy;

  /// فرق ساعة السيرفر عن ساعة الموبايل (عداد العرض بيتحسب بيه).
  final Duration skew;

  /// بيتزوّد كل ثانية والعرض مفتوح، عشان العداد يترسم من جديد.
  final int tick;

  /// رسالة تتعرض مرة واحدة (SnackBar) وبعدين تتنضف.
  final String? toast;

  /// البيانات المعروضة من الكاش المحفوظ، ومفيش رد حي لسه: تتعلّم «بيتحدّث…»
  /// وأزرار الأكشن تفضل مقفولة لحد أول رد حي.
  final bool stale;

  /// حالة «متاح» اللي المندوب داس عليها ولسه السيرفر ماردش. بتغلب رد السيرفر
  /// لحد ما الطلب يخلص، عشان السويتش يتغيّر فورًا بدل ما يلبس لحظة على الحالة
  /// القديمة لحد الـpoll الجاي. لو السيرفر فشل بتتشال فالسويتش بيرجع لحاله الصح.
  final bool? pendingAvailable;

  Map<String, dynamic>? get order => me?['order'] is Map
      ? Map<String, dynamic>.from(me!['order'] as Map)
      : null;
  Map<String, dynamic>? get offer => me?['offer'] is Map
      ? Map<String, dynamic>.from(me!['offer'] as Map)
      : null;
  bool get available =>
      pendingAvailable ?? (me?['courier']?['is_available'] == true);

  /// حقل boolean من رد السيرفر: جوه balance، أو في الجذر لو السيرفر حطه فوق.
  /// ممنوع نحسب المديونية من net هنا: السيرفر هو اللي بيقرر الحدود.
  bool _serverFlag(String key) {
    final b = me?['balance'];
    if (b is Map && b[key] == true) return true;
    return me?[key] == true;
  }

  /// الرصيد وصل حد التحذير (−٣٠٠): شريط أصفر، والشغل مكمّل.
  bool get debtWarning => _serverFlag('debt_warning');

  /// الرصيد وصل حد القفل (−٥٠٠): مفيش طلبات جديدة لحد ما يورّد.
  bool get debtBlocked => _serverFlag('debt_blocked');

  /// ساعة السيرفر دلوقتي.
  DateTime get serverNow => DateTime.now().add(skew);

  HomeState copy({
    Map<String, dynamic>? me,
    bool? loading,
    String? error,
    bool clearError = false,
    bool? locWarn,
    bool? locDenied,
    bool? busy,
    Duration? skew,
    int? tick,
    String? toast,
    bool clearToast = false,
    bool? stale,
    bool? pendingAvailable,
    bool clearPendingAvailable = false,
  }) => HomeState(
    me: me ?? this.me,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    locWarn: locWarn ?? this.locWarn,
    locDenied: locDenied ?? this.locDenied,
    busy: busy ?? this.busy,
    skew: skew ?? this.skew,
    tick: tick ?? this.tick,
    toast: clearToast ? null : (toast ?? this.toast),
    stale: stale ?? this.stale,
    pendingAvailable: clearPendingAvailable
        ? null
        : (pendingAvailable ?? this.pendingAvailable),
  );

  @override
  List<Object?> get props => [
    me,
    loading,
    error,
    locWarn,
    locDenied,
    busy,
    skew,
    tick,
    toast,
    stale,
    pendingAvailable,
  ];
}

/// ثواني الدورة الجاية.
///
/// - فشل متتالي: backoff ٦ → ١٢ → ٣٠ → ٦٠ (سقف ٦٠) بدل ما نلف كل ٣ ثواني على سيرفر واقع.
/// - لسه مفيش بيانات: أول ٣٠ ثانية كل ٣ ثواني، عشان أول شاشة تملأ بسرعة.
/// - فيه بيانات: الويب ٤ ثواني (مفيش push)، وأندرويد ٦٠ (الـFCM بيوصل فورًا).
int pollSeconds({
  required bool first,
  required bool web,
  required int failStreak,
  required bool hasData,
}) {
  const backoff = [6, 12, 30, 60];
  if (failStreak > 0) {
    final i = (failStreak - 1).clamp(0, backoff.length - 1);
    final b = backoff[i];
    final base = first ? 3 : (web ? 4 : 60);
    return b > base ? b : base;
  }
  if (!hasData && first) return 3;
  return web ? 4 : 60;
}

/// كل منطق الرئيسية: المتابعة، العرض، الحالة، والموقع.
/// الويدجت بترسم [HomeState] بس، ومفيش أي نداء سيرفر جوه ويدجت.
class HomeCubit extends Cubit<HomeState> {
  final CourierRepo _repo;
  final DateTime _startedAt = DateTime.now();

  Timer? _poll;
  Timer? _locTimer;
  Timer? _tick;
  StreamSubscription? _offerSub;
  StreamSubscription<Position>? _keepAlive;
  RealtimeFeed? _rt;

  int _locEvery = 0;
  String _keepKey = '';

  /// العرض اللي المنبه شغال عليه (expiry ms) — عشان مايرنّش مرتين على نفس العرض.
  int? _ringingFor;

  /// الـrealtime بيتفتح مرة واحدة، وبعد أول رد ناجح من /me.
  bool _rtStarted = false;

  /// تسجيل الموقع — بيتحقن fake في الاختبارات.
  final Future<LocationSend> Function() _sendLocation;

  /// هل إذن الموقع مقفول نهائيًا، وفتح إعدادات النظام — بيتحقنوا fake في الاختبارات.
  final Future<bool> Function() _permissionBlocked;
  final Future<bool> Function() _openAppSettings;

  /// إعادة محاولة واحدة سريعة لما السيرفر يرفض النقطة.
  Timer? _locRetry;

  HomeCubit({
    CourierRepo? repo,
    Map<String, dynamic>? preview,
    Future<LocationSend> Function()? sendLocationFn,
    Future<bool> Function()? permissionBlockedFn,
    Future<bool> Function()? openSettingsFn,
    bool? autoStart,
    bool previewIsStale = false,
  }) : _repo = repo ?? const ApiCourierRepo(),
       _sendLocation = sendLocationFn ?? sendLocation,
       _permissionBlocked = permissionBlockedFn ?? locationPermissionBlocked,
       _openAppSettings = openSettingsFn ?? openAppSettingsPage,
       _autoStart = autoStart ?? (preview == null),
       super(HomeState(me: preview, stale: preview != null && previewIsStale)) {
    if (_autoStart) start();
  }

  /// الاختبارات واللقطات بتدخل داتا جاهزة ومش عايزة شبكة؛ الشل الحقيقي بيدخل
  /// الكاش المحفوظ وعايز الـpolling يشتغل عادي.
  final bool _autoStart;

  /// عدد مرات الفشل المتتالية — بيحدد الـbackoff.
  int _failStreak = 0;

  void start() {
    // العروض بتوصل بالـpush على أندرويد، والويب بيسأل بسرعة.
    _offerSub = offerEvents.stream.listen((_) => load());
    // تحديث لحظى من السيرفر: عروضى وطلباتى بس (RLS على order_events).
    // لو فشل أى جزء منه، السؤال البطيء شغال زى ما هو.
    _rt = RealtimeFeed(
      path: 'courier/realtime',
      token: () => Api.token,
      prefKey: 'rt_refresh',
      onChange: load,
    );
    _boot();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed || state.offer == null) return;
      emit(state.copy(tick: state.tick + 1));
    });
  }

  /// أول فتحة: لو فيه كاش محفوظ لنفس المندوب، بيتعرض فورًا ومعلّم إنه قديم،
  /// وبعدين نسأل السيرفر. الكاش لمندوب تاني بيترمي في [readMeCache] ومش بيتعرض.
  Future<void> _boot() async {
    if (state.me == null) {
      final cached = await readMeCache(
        courierId: courierIdFromToken(Api.token),
      );
      if (!isClosed && state.me == null && cached != null) {
        // آخر حدود موقع معروفة من السيرفر بتتطبق قبل أول نبضة، بدل ما نستنى /me.
        applyLocationLimits(cached);
        emit(state.copy(me: cached, stale: true));
      }
    }
    if (isClosed) return;
    await load();
    if (isClosed) return;
    startPolling();
    // أول فتحة: لو كان متاح قبل ما يقفل التطبيق، موقعه على السيرفر بايت — نبضة فورًا.
    await pingLocationOnForeground();
  }

  void startPolling() {
    _poll?.cancel();
    // أندرويد: العرض/الحالة بيوصلوا لحظتها من الـFCM، فالدورة دى أمان بس كل دقيقة.
    // الويب: مفيش push، فبيفضل ٤ ثوانى.
    // أول ٣٠ ثانية بنجرّب كل ٣ ثوانى: لو أول نداء فشل، المندوب مايقعدش يستنى دقيقة وهو شايف شاشة فاضية.
    void schedule() {
      final first =
          DateTime.now().difference(_startedAt) < const Duration(seconds: 30);
      final secs = pollSeconds(
        first: first,
        web: kIsWeb,
        failStreak: _failStreak,
        hasData: state.me != null && !state.stale,
      );
      // بنستنى النداء يخلص قبل ما نحسب الدورة الجاية، عشان الـbackoff يشوف
      // نتيجة النداء الحالي مش اللي قبله.
      _poll = Timer(Duration(seconds: secs), () async {
        await load();
        if (!isClosed) schedule();
      });
    }

    schedule();
  }

  /// التطبيق رجع للمقدمة.
  Future<void> onResumed() async {
    if (_rtStarted) _rt?.wake();
    // الرجوع للمقدمة بيلغي الـbackoff: تحديث فوري وبعدها الدورة العادية.
    _failStreak = 0;
    await load();
    if (isClosed) return;
    startPolling();
    await pingLocationOnForeground();
  }

  /// نبضة موقع واحدة لما التطبيق يفتح أو يرجع للمقدمة وهو متاح.
  ///
  /// التوزيع فى السيرفر بيشترط آخر نقطة أحدث من ١٠ دقايق. من غير النبضة دى، المندوب
  /// اللى فاتح التطبيق ومتاح من غير طلب بيستنى دورة الـ٣٠٠ ثانية قبل ما السيرفر
  /// يشوفه، وأكتر لو التطبيق كان مقفول. النبضة بتخلى «متاح» معناها إنه متاح دلوقتى.
  /// وهو معاه طلب مفيش داعى: [syncLocationTimer] بيبعت فورًا فى الحالة دى.
  Future<void> pingLocationOnForeground() async {
    if (isClosed || state.order != null || !state.available) return;
    await sendLocationNow();
  }

  /// التطبيق راح للخلفية: العروض بتوصل بالـpush، فمفيش داعي نسأل.
  void onPaused() => _poll?.cancel();

  /// الـrealtime بيتفتح بعد أول رد ناجح من /me. لو التوكن ميت، أول نداء بيرجع 401
  /// والجذر بيروح لشاشة التفعيل، فمفيش داعى نبعت نداء realtime كمان بتوكن بايظ.
  void _startRealtimeOnce() {
    if (_rtStarted) return;
    _rtStarted = true;
    _rt?.start();
  }

  Future<void> load() async {
    if (state.loading) return;
    emit(state.copy(loading: true));
    try {
      final j = await _repo.me();
      final st = DateTime.tryParse('${j['server_time']}');
      final skew = st != null ? st.difference(DateTime.now()) : state.skew;
      if (isClosed) return;
      _failStreak = 0;
      emit(
        state.copy(
          me: j,
          loading: false,
          clearError: true,
          skew: skew,
          stale: false,
        ),
      );
      // آخر رد ناجح بيتحفظ عشان أول فتحة بعد كده تعرضه بدل شاشة انتظار.
      await saveMeCache(j);
      if (isClosed) return;
      _startRealtimeOnce();
      // pay_store_<id> ليه لازمة بس وهو معاه الطلب. أول ما الطلب يختفى من courier/me
      // (اتسلّم أو اتلغى أو رجع) بنمسح المبلغ المحفوظ من الجهاز.
      await prunePayStore((j['order'] as Map?)?['id']?.toString());
      if (isClosed) return;
      syncLocationTimer();
      syncAlarm();
    } catch (e) {
      if (isClosed) return;
      _failStreak++;
      // الجلسة خلصت (401 وملوش تجديد): الجذر بيحوّل لشاشة التفعيل بنفسه،
      // فمنعرضش "مفيش اتصال" ولا نفضل نلف على الفاضي.
      if (e is ApiError && e.code == 'UNAUTHENTICATED') {
        emit(state.copy(loading: false));
        return;
      }
      emit(state.copy(loading: false, error: errText(e)));
    }
  }

  /// شبكة أمان في المقدمة: لو فيه عرض مفتوح ومفيش منبه شغال عليه (الـpush ماجاش)
  /// نرنّ دلوقتي. ولو مفيش عرض، نتأكد إن المنبه ساكت.
  void syncAlarm() {
    final offer = state.offer;
    if (offer == null) {
      if (_ringingFor != null) {
        _ringingFor = null;
        stopOfferAlarm();
      }
      return;
    }
    final exp = DateTime.parse('${offer['offer_expires_at']}')
        .millisecondsSinceEpoch;
    if (_ringingFor != exp) {
      _ringingFor = exp;
      ringOffer({
        'expires_ms': '${exp - state.skew.inMilliseconds}',
        'order_id': offer['id'],
        'title': newOfferRef(offer['order_number']),
        'body': orderTotalLine('${offer['total']} ج', ''),
      });
    }
  }

  /// وهو معاه طلب: الموقع كل courier.location_seconds (إعداد الأدمن، موفّر للبطارية).
  /// غير كده وهو متاح: كل ٥ دقايق، عشان التوزيع يعرف هو فين تقريبًا.
  void syncLocationTimer() {
    final hasOrder = state.order != null;
    final on = hasOrder || state.available;
    final secs = (int.tryParse('${state.me?['location_seconds']}') ?? 45).clamp(
      15,
      300,
    );
    syncKeepAlive(on, hasOrder, secs);
    final every = hasOrder ? secs : 300;
    if (!on) {
      _locTimer?.cancel();
      _locTimer = null;
      _locEvery = 0;
      return;
    }
    if (_locTimer != null && _locEvery == every) return;
    _locTimer?.cancel();
    _locEvery = every;
    _locTimer = Timer.periodic(
      Duration(seconds: every),
      (_) => sendLocationNow(),
    );
    if (hasOrder) sendLocationNow();
  }

  /// بيسجّل نقطة واحدة ويترجم نتيجة السيرفر: النجاح بيشيل التحذير، والرفض
  /// بيبلّغ المندوب ويعيد المحاولة بعد شوية (بدل ما يفضل فاكر إن موقعه اتسجل).
  Future<void> sendLocationNow() async {
    final res = await _sendLocation();
    // الإذن المقفول نهائيًا هو الفرق بين «جرّب تاني» و«افتح الإعدادات».
    final denied = res.ok ? false : await _permissionBlocked();
    if (isClosed) return;
    if (res.ok) {
      if (state.locWarn || state.locDenied) {
        emit(state.copy(locWarn: false, locDenied: false));
      }
      return;
    }
    // الرفض ومفيش-قراية الاتنين معناهم إن آخر نقطة على السيرفر بايتة. قبل كده
    // حالة «مفيش قراية» كانت بترجع من غير أي بلاغ، فمندوب معاه طلب وموبايله فقد
    // الـGPS مكانش يشوف إن موقعه واقف.
    emit(
      state.copy(
        locWarn: true,
        locDenied: denied,
        toast: res == LocationSend.rejected
            ? kLocationRejected
            : (res == LocationSend.skipped ? kLocationWeak : kLocationStopped),
      ),
    );
    _locRetry?.cancel();
    // إعادة المحاولة للشبكة اللي وقعت أو القراية اللي مش موجودة. الرفض من
    // السيرفر والقراية الضعيفة مالهمش إعادة محاولة: السبب في القراية نفسها،
    // والدورة العادية (الموقع كل `secs` ثانية) هي اللي هتجيب قراية جديدة.
    if (res != LocationSend.rejected && res != LocationSend.skipped) {
      _locRetry = Timer(const Duration(seconds: 20), () {
        if (!isClosed) sendLocationNow();
      });
    }
  }

  /// المندوب محتاج يفعّل إذن الموقع من إعدادات النظام: النظام مش هيعرض دايلوج
  /// الإذن تاني بعد الرفض النهائي، فده المسار الوحيد.
  Future<void> openLocationSettings() async {
    await _openAppSettings();
  }

  /// أندرويد: ستريم موقع في خدمة أمامية بيخلّي التطبيق (والتسجيل) شغال والشاشة مقفولة.
  void syncKeepAlive(bool on, bool hasOrder, int secs) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final key = on ? '$hasOrder' : '';
    if (key == _keepKey) return;
    _keepKey = key;
    _keepAlive?.cancel();
    _keepAlive = null;
    if (!on) return;
    _keepAlive = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.medium,
        intervalDuration: Duration(seconds: secs),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: kAppName,
          notificationText: hasOrder
              ? kKeepAliveWithOrder
              : kKeepAliveAvailable,
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
    ).listen((_) {}, onError: (_) {});
  }

  /// تشغيل/إيقاف الاستلام.
  ///
  /// السويتش بيتغيّر فورًا (optimistic) قبل رد السيرفر، والطلب اللي في الطريق
  /// بيقفل السويتش مؤقتًا فدوسة تانية بسرعة بتتجاهل بدل ما تعمل flip-flop.
  /// فشل السيرفر بيرجّع الحالة الصح من `/me` وبيقول رسالة قصيرة.
  Future<void> toggleAvailable(bool v) async {
    if (state.busy) return;
    emit(state.copy(busy: true, pendingAvailable: v));
    try {
      // الحالة بتتكتب على السيرفر الأول: السويتش لازم يفضل زي ما المندوب ظبطه بعد أى تحديث،
      // والموقع مش شرط لكتابة الحالة. التوزيع لوحده هو اللي بيشترط موقع حديث.
      await _repo.setAvailable(v);
      if (v) {
        final res = await _sendLocation();
        final denied = res.ok ? false : await _permissionBlocked();
        if (isClosed) return;
        emit(
          state.copy(
            locWarn: !res.ok,
            locDenied: denied,
            toast: res.ok
                ? null
                : (res == LocationSend.rejected
                      ? kLocationRejected
                      : (res == LocationSend.skipped
                            ? kLocationWeak
                            : kAvailableNoLocation)),
            clearToast: res.ok,
          ),
        );
      } else if (!isClosed) {
        emit(state.copy(locWarn: false, locDenied: false));
      }
      // /me بيجيب الحالة الحقيقية من السيرفر، وبعدها بنشيل القيمة المتفائلة.
      await load();
      if (!isClosed) emit(state.copy(clearPendingAvailable: true));
    } catch (e) {
      if (!isClosed) {
        // فشل: بنشيل القيمة المتفائلة فالسويتش يرجع للحالة الصح، وبنعيد القراءة
        // من السيرفر بدل ما نفترض إن الحالة اتكتبت.
        emit(state.copy(clearPendingAvailable: true, toast: kAvailableFailed));
        await load();
      }
    } finally {
      if (!isClosed) emit(state.copy(busy: false));
    }
  }

  /// قبول أو رفض العرض المفتوح.
  Future<void> offerAction(String action) async {
    final offer = state.offer;
    if (offer == null) return;
    emit(state.copy(busy: true));
    try {
      await stopOfferAlarm();
      _ringingFor = null;
      await _repo.offerAction('${offer['id']}', action);
      if (action == 'accept') await sendLocationNow();
      await load();
    } catch (e) {
      if (!isClosed) emit(state.copy(toast: errText(e)));
      await load();
    } finally {
      if (!isClosed) emit(state.copy(busy: false));
    }
  }

  void toastShown() {
    if (state.toast != null) emit(state.copy(clearToast: true));
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    _locTimer?.cancel();
    _locRetry?.cancel();
    _keepAlive?.cancel();
    _tick?.cancel();
    _offerSub?.cancel();
    _rt?.stop();
    return super.close();
  }
}
