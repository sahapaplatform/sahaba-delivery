import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/history_repo.dart';

/// حالة سجل الطلبات: الصفوف، التحميل، الفشل، ومرشّح الصفحة اللي بعدها.
class HistoryState extends Equatable {
  const HistoryState({
    this.rows,
    this.loading = false,
    this.failed = false,
    this.loadingMore = false,
    this.nextBefore,
    this.nextBeforeId,
  });

  final List? rows;
  final bool loading;
  final bool failed;
  final bool loadingMore;

  /// مرشّح الصفحة اللي بعدها زي ما رجع من السيرفر. null = مفيش صفحة تانية.
  final String? nextBefore;
  final String? nextBeforeId;

  bool get hasMore => nextBefore != null;

  @override
  List<Object?> get props =>
      [rows, loading, failed, loadingMore, nextBefore, nextBeforeId];
}

/// منطق سجل الطلبات: صفحة أولى، إعادة محاولة لوحدها لو فشلت، وصفحات بعدها بالمرشّح.
class HistoryCubit extends Cubit<HistoryState> {
  final HistoryRepo _repo;
  int _tries = 0;
  Timer? _retry;

  HistoryCubit({HistoryRepo? repo, List? preview})
      : _repo = repo ?? const ApiHistoryRepo(),
        super(HistoryState(rows: preview)) {
    if (preview == null) load();
  }

  Future<void> load() async {
    if (state.loading) return;
    emit(HistoryState(rows: state.rows, loading: true));
    try {
      final page = await _repo.orders();
      if (isClosed) return;
      emit(HistoryState(
        rows: page.rows,
        nextBefore: page.nextBefore,
        nextBeforeId: page.nextBeforeId,
      ));
    } catch (_) {
      if (isClosed) return;
      emit(HistoryState(rows: state.rows, failed: true));
      // محاولة تانية لوحدها كل ٥ ثوانى (٦ مرات) بدل ما الشاشة تقعد على السبندر للأبد.
      if (state.rows == null && _tries++ < 6) {
        _retry?.cancel();
        _retry = Timer(const Duration(seconds: 5), () {
          if (!isClosed) load();
        });
      }
    }
  }

  /// الصفحة اللي بعدها: بتتضاف على اللي موجود، ومفيش صف بيتكرر.
  /// من غير مرشّح (نسخة سيرفر قديمة أو خلصت الصفحات) بتعمل لا شيء.
  Future<void> loadMore() async {
    final before = state.nextBefore;
    if (state.loading || state.loadingMore || before == null) return;
    final have = state.rows ?? const [];
    emit(HistoryState(
      rows: have,
      loadingMore: true,
      nextBefore: before,
      nextBeforeId: state.nextBeforeId,
    ));
    try {
      final page =
          await _repo.orders(before: before, beforeId: state.nextBeforeId);
      if (isClosed) return;
      final ids = <Object?>{
        for (final r in have)
          if (r is Map) r['id'],
      };
      final add = <Object?>[
        for (final r in page.rows)
          if (r is! Map || !ids.contains(r['id'])) r,
      ];
      emit(HistoryState(
        rows: [...have, ...add],
        nextBefore: page.nextBefore,
        nextBeforeId: page.nextBeforeId,
      ));
    } catch (_) {
      if (isClosed) return;
      // فشل صفحة زيادة مبيغطّيش السجل اللي ظاهر: بنسيب الصفوف والمرشّح عشان الزر يشتغل تاني.
      emit(HistoryState(
        rows: have,
        nextBefore: before,
        nextBeforeId: state.nextBeforeId,
      ));
    }
  }

  /// زر "حاول تاني": نبدأ العد من الأول.
  void retry() {
    _tries = 0;
    emit(const HistoryState());
    load();
  }

  @override
  Future<void> close() {
    _retry?.cancel();
    return super.close();
  }
}
