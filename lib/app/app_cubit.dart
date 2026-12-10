import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/api_errors.dart';
import '../core/constants/app_strings.dart';
import '../core/network/api.dart';
import '../core/storage/secure_store.dart';
import 'app_repo.dart';

/// حالة جذر التطبيق: داخل ولا لأ، ورسالة تتعرض على شاشة التفعيل.
class AppState extends Equatable {
  const AppState({required this.signedIn, this.notice});

  final bool signedIn;
  final String? notice;

  @override
  List<Object?> get props => [signedIn, notice];
}

/// منطق الجذر: الجلسة والخروج. الشاشات بتتبدل من هنا، مش بتنقل بنفسها.
class AppCubit extends Cubit<AppState> {
  final AppRepo _repo;

  AppCubit({AppRepo? repo, String? initialNotice})
      : this._(repo ?? const ApiAppRepo(), initialNotice);

  AppCubit._(this._repo, String? initialNotice)
      : super(
          AppState(
            signedIn: _repo.signedIn,
            // سبب محفوظ من الجلسة اللي اتقفلت (جهاز تاني مثلًا) بيتعرض لما التطبيق يتفتح من جديد.
            notice: _repo.signedIn
                ? null
                : sessionReasonAr[initialNotice] ?? null,
          ),
        ) {
    // الجلسة لما تخلص من أي نداء: الجذر بيرجع لشاشة التفعيل برسالة، مش طبقة الاتصال.
    Api.onSignedOut = sessionExpired;
  }

  /// التفعيل نجح: السبب المحفوظ بيتشال، مابقاش له لازمة.
  void loginDone() {
    unawaited(SecureStore.deleteSignOutReason());
    emit(const AppState(signedIn: true));
  }

  /// الجلسة خلصت (401 من أي نداء): نرجع لشاشة التفعيل برسالة.
  /// لو السيرفر بعت سبب معروف بنعرض رسالته، وإلا النص العام زي ما هو بالظبط.
  void sessionExpired() {
    if (!state.signedIn) return;
    final reasonMsg = sessionReasonAr[Api.signOutReason];
    emit(AppState(signedIn: false, notice: reasonMsg ?? kSessionEnded));
  }

  Future<void> logout() async {
    await _repo.logout();
    if (!isClosed) emit(const AppState(signedIn: false));
  }
}
