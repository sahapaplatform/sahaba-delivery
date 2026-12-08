import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/section_head.dart';
import '../../history/domain/history_repo.dart';
import '../../history/presentation/history_list.dart';
import 'balance_boxes.dart';
import '../../home/presentation/stale_banner.dart';
import '../../home/state/home_cubit.dart';

/// تاب المحفظة: التلات صناديق والصافي، وبعدهم الطلبات السابقة.
class WalletTab extends StatelessWidget {
  /// داتا جاهزة للعرض في لقطات الشاشة بدون سيرفر.
  final List? historyPreview;

  /// بيتحقن fake في الاختبارات.
  final HistoryRepo? historyRepo;

  const WalletTab({super.key, this.historyPreview, this.historyRepo});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<HomeCubit, HomeState>(builder: (context, st) => _content(st));

  Widget _content(HomeState st) {
    final m = st.me;
    if (m == null) return const SizedBox.shrink();
    final balance = m['balance'] is Map
        ? Map<String, dynamic>.from(m['balance'] as Map)
        : <String, dynamic>{};
    final parts = m['pay_parts_recent'] is Map
        ? Map<String, dynamic>.from(m['pay_parts_recent'] as Map)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // أرقام المحفظة من كاش: تتعلّم إنها قديمة لحد ما التحديث يوصل.
        if (st.stale)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StaleBanner(compact: true),
            ),
          ),
        const SectionHead(kHeadWallet),
        BalanceBoxes(balance, parts: parts),
        const SectionHead(kHeadHistory),
        HistoryList(preview: historyPreview, repo: historyRepo),
      ],
    );
  }
}
