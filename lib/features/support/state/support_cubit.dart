import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/links.dart';

/// حالة شاشة الدعم: بنفتح واتساب، ولو مفتحش بنعرض الرقم.
class SupportState extends Equatable {
  const SupportState({this.opening = false, this.failedNumber});

  final bool opening;

  /// الرقم اللي واتساب مفتحش عليه — الشاشة بتعرضه في نافذة.
  final String? failedNumber;

  @override
  List<Object?> get props => [opening, failedNumber];
}

/// منطق الدعم: فتح محادثة واتساب مع رقم الدعم اللي جاي من السيرفر.
class SupportCubit extends Cubit<SupportState> {
  SupportCubit() : super(const SupportState());

  Future<void> openWhatsapp(String number) async {
    if (number.isEmpty || state.opening) return;
    emit(const SupportState(opening: true));
    var ok = false;
    try {
      // على الويب نافذة جديدة بعد الضغط ممكن تتقفل من المتصفح، فبيفتح في نفس التاب.
      // لو فشل برضه، بنعرض الرقم.
      ok = await launchUrl(Uri.parse(whatsappUrl(number)),
          mode: LaunchMode.externalApplication, webOnlyWindowName: kIsWeb ? '_self' : null);
    } catch (_) {}
    if (isClosed) return;
    emit(SupportState(failedNumber: ok ? null : number));
  }

  /// النافذة اتقفلت، مفيش رقم فاشل معلّق.
  void dialogClosed() => emit(const SupportState());
}
