import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart' show Position;

import '../../../core/constants/app_strings.dart';
import '../../../core/location/location_service.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/pay_store.dart';
import '../../../core/utils/format.dart';
import '../domain/order_repo.dart';

/// حالة بانل الطلب: الطلب نفسه، الشغل الجاري، رسالة الخطأ، نافذة معلومات،
/// والمبلغ اللي المندوب دفعه للتاجر (محفوظ على الجهاز للطلب المفتوح).
class OrderState extends Equatable {
  const OrderState({
    required this.order,
    this.busy = false,
    this.message,
    this.info,
    this.payStore,
  });

  final Map<String, dynamic> order;
  final bool busy;
  final String? message;
  final String? info;
  final String? payStore;

  @override
  List<Object?> get props => [order, busy, message, info, payStore];
}

/// منطق الطلب: كود الاستلام والتسليم، الإرجاع، الفشل، ومشكلة التاجر.
/// كل نداءات السيرفر من هنا؛ البانل بيرسم [OrderState] بس.
/// نتيجة محاولة طلب الفشل — الشاشة بتتصرف على أساسها.
enum FailOutcome {
  /// اتبعت للدعم.
  sent,

  /// السيرفر عايز سبب مقبول (نسخة قديمة أو سبب مرفوض): نعيد الاختيار.
  reasonRequired,

  /// الطلب مش قابل للفشل دلوقتي (اتسلّم/اتلغى): الشاشة اتحدّثت والرسالة واضحة.
  notAllowed,

  /// فشل لأي سبب تاني، والرسالة معروضة في البانل.
  failed,
}

class OrderCubit extends Cubit<OrderState> {
  final OrderRepo _repo;

  /// بيندى بعد أي تغيير حقيقي، عشان الشل يعيد جلب حالة المندوب.
  final Future<void> Function()? onChanged;

  /// تسجيل الموقع — بيتحقن fake في الاختبارات.
  final Future<LocationSend> Function() _sendLocation;

  /// قراية موقع سريعة للكود — بيتحقن fake في الاختبارات.
  final Future<Position?> Function() _position;

  /// سقف الانتظار لقراية الموقع قبل الكود: السيرفر بيقبل من غيره.
  final Duration _positionTimeout;

  OrderCubit({
    required Map<String, dynamic> order,
    OrderRepo? repo,
    this.onChanged,
    Future<LocationSend> Function()? sendLocationFn,
    Future<Position?> Function()? positionFn,
    Duration positionTimeout = const Duration(seconds: 2),
  }) : _repo = repo ?? const ApiOrderRepo(),
       _sendLocation = sendLocationFn ?? sendLocation,
       _position = positionFn ?? quickPosition,
       _positionTimeout = positionTimeout,
       super(OrderState(order: order)) {
    _readPayStore();
  }

  String get _id => '${state.order['id']}';

  /// الموقع لو جه في [_positionTimeout]، وإلا null. الكود هو الإثبات (قرار
  /// 2026-12-08) فممنوع أي انتظار طويل على الـGPS يقفل الزرار.
  Future<Position?> _fastPosition() async {
    try {
      return await _position().timeout(_positionTimeout);
    } catch (_) {
      return null;
    }
  }

  OrderState _copy({
    Map<String, dynamic>? order,
    bool? busy,
    String? message,
    bool clearMessage = false,
    String? info,
    bool clearInfo = false,
    String? payStore,
    bool clearPayStore = false,
  }) => OrderState(
    order: order ?? state.order,
    busy: busy ?? state.busy,
    message: clearMessage ? null : (message ?? state.message),
    info: clearInfo ? null : (info ?? state.info),
    payStore: clearPayStore ? null : (payStore ?? state.payStore),
  );

  /// الشل بيعيد جلب الطلب بعد كل تحديث: البانل بياخد النسخة الجديدة.
  void setOrder(Map<String, dynamic> order) {
    if (identical(order, state.order)) return;
    emit(_copy(order: order));
  }

  Future<void> _readPayStore() async {
    final v = await readPayStore(_id);
    if (isClosed || v == null) return;
    emit(_copy(payStore: v));
  }

  /// تأكيد الكود. بيرجع true لو الكود صح (الشاشة بتفضي الصندوق).
  Future<bool> verify(String purpose, String code) async {
    if (state.busy) return false;
    emit(_copy(busy: true, clearMessage: true));
    try {
      // قرار 2026-12-08: الكود المطابق إثبات، والموقع إشارة للمشرف مش شرط —
      // فبنبعت بأسرع موقع متاح (أو من غيره) بدل ما نستنى الـGPS.
      final pos = await _fastPosition();
      final r = await _repo.verify(
        _id,
        purpose,
        code,
        lat: pos?.latitude,
        lng: pos?.longitude,
      );
      if (r['ok'] != true) {
        emit(
          _copy(
            busy: false,
            message: r['error'] == 'CODE_LOCKED' || (r['remaining'] ?? 1) == 0
                ? kCodeLocked
                : codeWrongLeft(r['remaining'] ?? r['attempts_left']),
          ),
        );
        return false;
      }
      if (purpose == 'pickup') {
        // بنخزّن الرقم الخام مش نص منسق: "100 ج" مش قابل للتحويل لرقم بعد كده.
        final raw = r['pay_store'] == null
            ? null
            : '${num.tryParse('${r['pay_store']}') ?? ''}';
        if (raw != null && raw.isNotEmpty) await writePayStore(_id, raw);
        emit(
          _copy(
            busy: false,
            payStore: raw,
            clearPayStore: raw == null,
            info: (num.tryParse('$raw') ?? 0) > 0
                ? payStoreInfo(money(raw))
                : null,
          ),
        );
      } else {
        // الطلب خلص: المبلغ اللي كان هيتدفع للتاجر مالوش لازمة على الجهاز بعد كده
        await forgetPayStore(_id);
        emit(
          _copy(
            busy: false,
            clearPayStore: true,
            info: deliveredInfo(money(r['courier_fee'])),
          ),
        );
      }
      await onChanged?.call();
      return true;
    } catch (e) {
      if (!isClosed) emit(_copy(busy: false, message: errText(e)));
      return false;
    }
  }

  /// المندوب بيقول «أنا عند المكان»: بنبعت موقعنا الحالي فورًا (بدل ما نستنى الدورة)
  /// وبنعيد جلب الطلب عشان السيرفر يحدّد الوصول.
  Future<void> refreshLocation() async {
    if (state.busy) return;
    emit(_copy(busy: true, clearMessage: true));
    final res = await _sendLocation();
    if (!isClosed) {
      emit(
        _copy(
          busy: false,
          message: res.ok
              ? null
              : (res == LocationSend.rejected
                    ? kLocationRejected
                    : kLocationNeededForArrival),
          clearMessage: res.ok,
        ),
      );
    }
    // الرفض مش خطأ نهائي: بنعيد المحاولة بعد شوية بدل ما نسيب آخر نقطة قديمة على
    // السيرفر، ولو نجحت بنشيل الرسالة.
    if (res == LocationSend.rejected) _retryLocation();
    await onChanged?.call();
  }

  void _retryLocation() {
    Future.delayed(const Duration(seconds: 15), () async {
      if (isClosed) return;
      final again = await _sendLocation();
      if (isClosed) return;
      if (again.ok) emit(_copy(message: null, clearMessage: true));
      await onChanged?.call();
    });
  }

  /// تأكيد إرجاع الطلب للتاجر بكود الإرجاع.
  Future<bool> returnOrder(String code) async {
    if (state.busy) return false;
    emit(_copy(busy: true, clearMessage: true));
    try {
      final r = await _repo.returnOrder(_id, code);
      if (r['ok'] != true) {
        emit(
          _copy(
            busy: false,
            message: (r['remaining'] ?? 1) == 0
                ? kTooManyTriesSupport
                : kCodeWrong,
          ),
        );
        return false;
      }
      emit(_copy(busy: false, info: kReturnDone));
      await onChanged?.call();
      return true;
    } catch (e) {
      if (!isClosed) emit(_copy(busy: false, message: errText(e)));
      return false;
    }
  }

  /// طلب فشل للدعم بالسبب اللي المندوب اختاره ([reason] من [failReasons]).
  /// بترجع [FailOutcome] عشان الشاشة تعرف تعيد الاختيار أو تسيب الرسالة بس.
  Future<FailOutcome> fail(String reason) async {
    if (state.busy) return FailOutcome.failed;
    emit(_copy(busy: true, clearMessage: true));
    try {
      final pos = await _fastPosition();
      await _repo.fail(_id, reason, lat: pos?.latitude, lng: pos?.longitude);
      if (!isClosed) emit(_copy(busy: false, info: kFailSent));
      await onChanged?.call();
      return FailOutcome.sent;
    } on ApiError catch (e) {
      if (isClosed) return FailOutcome.failed;
      // السيرفر رفض من غير سبب مقبول: سبب مش في القايمة أو نسخة قديمة.
      if (e.code == 'FAIL_REASON_REQUIRED') {
        emit(_copy(busy: false, message: kFailReasonRequired));
        return FailOutcome.reasonRequired;
      }
      // الطلب اتسلّم أو اتلغى أو مش في حالة تسمح بالفشل: نحدّث الشاشة.
      if (e.code == 'INVALID_STATUS_TRANSITION') {
        emit(_copy(busy: false, message: kFailNotAllowed));
        await onChanged?.call();
        return FailOutcome.notAllowed;
      }
      emit(_copy(busy: false, message: errText(e)));
      return e.code == 'INVALID_REQUEST'
          ? FailOutcome.reasonRequired
          : FailOutcome.failed;
    } catch (e) {
      if (!isClosed) emit(_copy(busy: false, message: errText(e)));
      return FailOutcome.failed;
    }
  }

  /// إبلاغ الدعم بمشكلة في الطلب (مقفول، مش جاهز...).
  Future<void> storeProblem(String note) async {
    emit(_copy(busy: true, clearMessage: true));
    try {
      await _repo.storeProblem(_id, note);
      emit(_copy(busy: false, info: kProblemSent));
    } catch (e) {
      if (!isClosed) emit(_copy(busy: false, message: errText(e)));
    }
  }

  /// النافذة اتقفلت.
  void infoShown() => emit(_copy(clearInfo: true));
}
