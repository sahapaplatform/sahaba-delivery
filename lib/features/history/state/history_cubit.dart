import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/history_repo.dart';

/// حالة سجل الطلبات: الصفوف، التحميل، والفشل.
class HistoryState extends Equatable {
  const HistoryState({this.rows, this.loading = false, this.failed = false});

  final List? rows;
  final bool loading;
  final bool failed;

  @override
  List<Object?> get props => [rows, loading, failed];
}

/// منطق سجل الطلبات: نداء واحد، وإعادة محاولة لوحده لو أول مرة فشلت.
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
      final rows = await _repo.orders();
      if (isClosed) return;
      emit(HistoryState(rows: rows));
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
