import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../state/support_cubit.dart';

/// شاشة الدعم (أيقونة السماعة): كلّم الدعم، مشكلة في الطلب، العميل مردش/رفض.
/// بترجع 'problem' أو 'fail' — الشل هو اللي بينفذ نفس نداءات السيرفر.
class SupportPage extends StatelessWidget {
  final String whatsapp;
  final bool hasOrder;
  final bool pickedUp;
  final bool failPending;
  final dynamic orderNumber;
  const SupportPage({
    super.key,
    required this.whatsapp,
    required this.hasOrder,
    required this.pickedUp,
    this.failPending = false,
    this.orderNumber,
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => SupportCubit(),
        child: _SupportView(
          whatsapp: whatsapp,
          hasOrder: hasOrder,
          pickedUp: pickedUp,
          failPending: failPending,
          orderNumber: orderNumber,
        ),
      );
}

class _SupportView extends StatelessWidget {
  final String whatsapp;
  final bool hasOrder;
  final bool pickedUp;
  final bool failPending;
  final dynamic orderNumber;
  const _SupportView({
    required this.whatsapp,
    required this.hasOrder,
    required this.pickedUp,
    required this.failPending,
    this.orderNumber,
  });

  Widget tile(BuildContext c, IconData icon, Color color, String title, String sub, VoidCallback? onTap) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          leading: Icon(icon, color: onTap == null ? Colors.grey : color, size: 32),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          subtitle: Text(sub),
          onTap: onTap,
          enabled: onTap != null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return BlocListener<SupportCubit, SupportState>(
      listenWhen: (p, c) => c.failedNumber != null && p.failedNumber == null,
      listener: (context, st) async {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text(kWhatsappNotOpened),
            content: SelectableText('$kSupportNumberIs: +${st.failedNumber}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text(kOk))],
          ),
        );
        if (context.mounted) context.read<SupportCubit>().dialogClosed();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text(kSupportTitle)),
        body: ListView(padding: const EdgeInsets.all(10), children: [
          tile(
              context,
              Icons.chat_outlined,
              kBrand,
              kTalkToSupport,
              whatsapp.isEmpty ? kSupportNumberMissing : kSupportWhatsapp,
              whatsapp.isEmpty ? null : () => context.read<SupportCubit>().openWhatsapp(whatsapp)),
          const SizedBox(height: 4),
          if (hasOrder)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(orderRef(orderNumber), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800)),
            ),
          tile(context, Icons.report_problem_outlined, Colors.orange.shade800, kOrderProblem,
              hasOrder ? kOrderProblemSub : kNoCurrentOrder,
              hasOrder ? () => Navigator.pop(context, 'problem') : null),
          tile(
              context,
              Icons.person_off_outlined,
              Colors.red,
              kCustomerNoAnswer,
              failPending ? kWaitingSupportApproval : (pickedUp ? kSendFailToSupport : kAfterPickupOnly),
              pickedUp && !failPending ? () => Navigator.pop(context, 'fail') : null),
        ]),
      ),
    );
  }
}
