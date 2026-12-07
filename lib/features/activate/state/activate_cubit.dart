import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/network/api.dart';
import '../../../core/network/api_error.dart';
import '../../../core/push/push_service.dart';
import '../domain/activate_repo.dart';

/// حالة شاشة التفعيل: شغّال، ورسالة واحدة تتعرض تحت الكود.
class ActivateState extends Equatable {
  const ActivateState({this.busy = false, this.message, this.isError = false});

  final bool busy;
  final String? message;
  final bool isError;

  ActivateState copyWith({bool? busy, String? message, bool? isError}) => ActivateState(
        busy: busy ?? this.busy,
        message: message,
        isError: isError ?? this.isError,
      );

  @override
  List<Object?> get props => [busy, message, isError];
}

/// منطق التفعيل: طلب كود جديد، وتفعيل الجهاز.
class ActivateCubit extends Cubit<ActivateState> {
  final ActivateRepo _repo;

  ActivateCubit({ActivateRepo? repo})
      : _repo = repo ?? const ApiActivateRepo(),
        super(const ActivateState());

  /// "نسيت الكود": كود جديد على الإيميل. مش بنقول لو الرقم مش مسجّل.
  Future<void> forgotCode(String phone) async {
    if (state.busy) return;
    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
      emit(const ActivateState(message: kPhoneFirst, isError: true));
      return;
    }
    emit(const ActivateState(busy: true));
    try {
      await _repo.forgotCode(phone);
      if (isClosed) return;
      emit(const ActivateState(message: kCodeSentToEmail));
    } catch (e) {
      if (isClosed) return;
      emit(ActivateState(
        message: e is ApiError && e.code == 'RATE_LIMITED' ? kTooManyTries : errText(e),
        isError: true,
      ));
    }
  }

  /// تفعيل الجهاز. بيرجع true لما ينجح، والشاشة اللي بعدها مسؤولية [AppCubit].
  Future<bool> activate(String phone, String code) async {
    if (state.busy) return false;
    emit(ActivateState(busy: true, message: state.message, isError: state.isError));
    try {
      final token = await _repo.activate(phone, code);
      await Api.saveToken(token);
      await askNotificationPermissions();
      unawaited(registerPushToken());
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(ActivateState(
        message: e is ApiError && e.code == 'INVALID_CODE' ? kPhoneOrCodeWrong : errText(e),
        isError: true,
      ));
      return false;
    }
  }
}
