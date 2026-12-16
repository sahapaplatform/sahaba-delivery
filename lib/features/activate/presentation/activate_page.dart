import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/otp_code.dart';
import '../domain/activate_repo.dart';
import '../state/activate_cubit.dart';

/// شاشة التفعيل: رقم التليفون وكود الدعم.
/// الشاشة بترسم [ActivateState] بس؛ النداءات كلها في [ActivateCubit].
class ActivatePage extends StatelessWidget {
  /// بيتنادى بعد نجاح التفعيل — الجذر هو اللي بيفتح الشل.
  final VoidCallback onActivated;

  /// رسالة جاية من الجذر (مثال: الجلسة انتهت).
  final String? notice;

  /// بيتحقن fake في الاختبارات.
  final ActivateRepo? repo;

  const ActivatePage({super.key, required this.onActivated, this.notice, this.repo});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => ActivateCubit(repo: repo),
        child: _ActivateView(onActivated: onActivated, notice: notice),
      );
}

class _ActivateView extends StatefulWidget {
  final VoidCallback onActivated;
  final String? notice;
  const _ActivateView({required this.onActivated, this.notice});

  @override
  State<_ActivateView> createState() => _ActivateViewState();
}

class _ActivateViewState extends State<_ActivateView> {
  final phone = TextEditingController();
  final code = TextEditingController();

  ActivateCubit get _cubit => context.read<ActivateCubit>();

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final ok = await _cubit.activate(phone.text.trim(), code.text.trim());
    if (ok && mounted) widget.onActivated();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActivateCubit, ActivateState>(
      builder: (context, st) {
        final message = st.message ?? widget.notice;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(10),
                child: ConstrainedBox(
                  // على سطح المكتب الحقل كان بيمدّ على عرض الشاشة كلها والليبل بيدخل
                  // جوه القيمة، وخانات الكود بتطلع بره الشاشة. عرض أقصى ثابت بيحل الاتنين.
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Image.asset('assets/logo.webp', height: 110),
                  const SizedBox(height: 16),
                  const Text(kActivateTitle, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
                  const SizedBox(height: 6),
                  const Text(kActivateSubtitle, textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
                  const SizedBox(height: 22),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: kPhoneLabel, border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(height: 54, child: OtpCode(controller: code, length: 6, softCurrent: true)),
                  if (message != null) ...[
                    const SizedBox(height: 10),
                    Text(message, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(onPressed: st.busy ? null : _go, child: Text(st.busy ? '...' : kActivateBtn)),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: st.busy ? null : () => _cubit.forgotCode(phone.text.trim()),
                    child: const Text(kForgotCodeBtn),
                  ),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
