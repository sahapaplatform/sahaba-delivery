import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_head.dart';
import '../../order/domain/order_repo.dart';
import '../../order/presentation/order_panel.dart';
import '../state/home_cubit.dart';
import 'offer_card.dart';

/// تاب الرئيسية: العرض المفتوح، والطلب الحالي، أو "مفيش طلبات".
class HomeTab extends StatelessWidget {
  /// مفتاح البانل — الشل بيستخدمه لأوامر الدعم (مشكلة/فشل).
  final GlobalKey<OrderPanelState>? panelKey;

  /// بيتحقن fake في الاختبارات.
  final OrderRepo? orderRepo;

  const HomeTab({super.key, this.panelKey, this.orderRepo});

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeCubit, HomeState>(
    builder: (context, st) => _content(context, st),
  );

  Widget _content(BuildContext context, HomeState st) {
    final cubit = context.read<HomeCubit>();
    final offer = st.offer;
    final order = st.order;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offer != null) ...[
          const SectionHead(kHeadOffer),
          OfferCard(
            offer: offer,
            skew: st.skew,
            busy: st.busy || st.stale,
            onAction: cubit.offerAction,
          ),
        ],
        if (order != null)
          OrderPanel(
            key: panelKey,
            order: order,
            repo: orderRepo,
            onChanged: cubit.load,
          ),
        if (offer == null && order == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Center(
              child: Text(
                // القفل مش زي «مفيش طلبات»: لازم المندوب يعرف إن السبب مديونية.
                st.debtBlocked ? kDebtBlockedEmpty : kNoOrdersNow,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted, fontSize: 16),
              ),
            ),
          ),
      ],
    );
  }
}
