import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/network/api.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../account/presentation/account_tab.dart';
import '../../history/domain/history_repo.dart';
import '../../home/domain/courier_repo.dart';
import '../../home/presentation/availability_switch.dart';
import '../../home/presentation/debt_banner.dart';
import '../../home/presentation/home_tab.dart';
import '../../home/presentation/location_banner.dart';
import '../../home/presentation/stale_banner.dart';
import '../../home/state/home_cubit.dart';
import '../../order/domain/order_repo.dart';
import '../../order/presentation/order_panel.dart';
import '../../wallet/presentation/wallet_tab.dart';
import '../state/shell_cubit.dart';

/// الشل: الأب بار (سويتش الاستلام + الدعم)، التابات التلاتة، وشريط التنقل.
class ShellPage extends StatelessWidget {
  /// داتا جاهزة للعرض في لقطات الشاشة بدون سيرفر.
  final Map<String, dynamic>? previewMe;

  /// الـ[previewMe] داتا محفوظة (كاش) مش رد حي: تتعلّم «بيتحدّث…» والأكشن مقفول.
  final bool previewIsStale;

  /// بيتحقن fake في الاختبارات.
  final CourierRepo? courierRepo;
  final HistoryRepo? historyRepo;
  final OrderRepo? orderRepo;

  const ShellPage({
    super.key,
    this.previewMe,
    this.previewIsStale = false,
    this.courierRepo,
    this.historyRepo,
    this.orderRepo,
  });

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => HomeCubit(
          repo: courierRepo,
          preview: previewMe,
          previewIsStale: previewIsStale,
        ),
      ),
      BlocProvider(create: (_) => ShellCubit()),
    ],
    child: _ShellView(
      previewMe: previewMe,
      historyRepo: historyRepo,
      orderRepo: orderRepo,
    ),
  );
}

class _ShellView extends StatefulWidget {
  final Map<String, dynamic>? previewMe;
  final HistoryRepo? historyRepo;
  final OrderRepo? orderRepo;
  const _ShellView({this.previewMe, this.historyRepo, this.orderRepo});

  @override
  State<_ShellView> createState() => _ShellViewState();
}

class _ShellViewState extends State<_ShellView> with WidgetsBindingObserver {
  final panelKey = GlobalKey<OrderPanelState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    final cubit = context.read<HomeCubit>();
    if (s == AppLifecycleState.resumed) {
      // جلسة أطول بدري: التجديد مش مستني 401 (بند انتهاء جلسة المندوب 2026-12-09).
      unawaited(Api.refreshQuietly());
      cubit.onResumed();
    } else {
      cubit.onPaused();
    }
  }

  // Headset: شاشة دعم واحدة (واتساب، مشكلة في الطلب، العميل مردش). نفس نداءات السيرفر.
  Future<void> _support() async {
    final m = context.read<HomeCubit>().state.me;
    final o = m?['order'] as Map?;
    final act = await openSupport(
      context,
      whatsapp: '${m?['support_whatsapp'] ?? ''}',
      hasOrder: o != null && o['courier_failed_at'] == null,
      pickedUp:
          o != null &&
          o['pickup_verified_at'] != null &&
          o['courier_failed_at'] == null,
      failPending: o != null && o['fail_pending'] == true,
      orderNumber: o?['order_number'],
    );
    if (!mounted) return;
    if (act == 'problem') panelKey.currentState?.storeProblem();
    if (act == 'fail') panelKey.currentState?.fail();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeCubit, HomeState>(
    builder: (context, st) => BlocBuilder<ShellCubit, ShellState>(
      builder: (context, shellState) => _view(context, st, shellState.tab),
    ),
  );

  Widget _view(BuildContext context, HomeState st, int tab) {
    final home = context.read<HomeCubit>();
    final shell = context.read<ShellCubit>();
    final m = st.me;
    const titles = [kTabHome, kTabWallet, kTabAccount];
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
      listener: (context, s) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.toast!)));
        home.toastShown();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 44,
          actions: [
            if (m != null && tab == 0)
              AvailabilitySwitch(
                available: st.available,
                locked:
                    st.busy || st.stale || st.order != null || st.offer != null,
                busy: st.busy || st.stale,
                onChanged: home.toggleAvailable,
                onLockedTap: () {
                  final sm = ScaffoldMessenger.of(context);
                  sm.hideCurrentSnackBar();
                  sm.showSnackBar(
                    const SnackBar(content: Text(kCannotChangeStateWithOrder)),
                  );
                },
              ),
            if (m != null)
              IconButton(
                tooltip: kSupportTooltip,
                visualDensity: VisualDensity.compact,
                iconSize: 22,
                icon: const Icon(Icons.headset_mic_outlined),
                onPressed: _support,
              ),
            const SizedBox(width: 4),
          ],
          title: m == null
              ? const Text(kAppName)
              : tab == 0 && m['courier']?['number'] != null
              ? Row(
                  children: [
                    Text(titles[tab], style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '#${m['courier']['number']}  ${m['courier']['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: kMuted,
                        ),
                      ),
                    ),
                  ],
                )
              : Text(titles[tab], style: const TextStyle(fontSize: 16)),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: shell.selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.two_wheeler_outlined),
              selectedIcon: Icon(Icons.two_wheeler),
              label: kTabHome,
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: kTabWallet,
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: kTabAccount,
            ),
          ],
        ),
        body: m == null
            ? Center(
                child: st.error != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(st.error!),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: home.load,
                            child: const Text(kRetry),
                          ),
                        ],
                      )
                    : const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text(kConnecting, style: TextStyle(color: kMuted)),
                        ],
                      ),
              )
            : Column(
                children: [
                  // البيانات المعروضة من الكاش: تتعلّم، والأكشن يفضل مقفول.
                  // الشريط الكامل في الرئيسية بس (هي اللي فيها الأزرار)؛ المحفظة
                  // عليها علامة صغيرة جنب الأرقام نفسها.
                  if (st.stale && tab == 0) const StaleBanner(),
                  // شريط المديونية فوق أي حاجة في الرئيسية: بيبان حتى وهو معاه طلب،
                  // لأن الطلب بيملأ الشاشة وبيتخطى تاب الرئيسية.
                  if (tab == 0 && st.debtBlocked)
                    const DebtBanner(blocked: true)
                  else if (tab == 0 && st.debtWarning)
                    const DebtBanner(blocked: false),
                  if (tab == 0 &&
                      st.available &&
                      (st.locWarn || m['courier']?['location_ok'] == false))
                    LocationBanner(
                      busy: st.busy,
                      permissionBlocked: st.locDenied,
                      onRetry: () => home.toggleAvailable(true),
                      // الإذن مقفول نهائيًا: مفيش دايلوج تاني، فبنوديه الإعدادات.
                      onOpenSettings: st.locDenied
                          ? home.openLocationSettings
                          : null,
                    ),
                  Expanded(child: _body(m, st, tab)),
                ],
              ),
      ),
    );
  }

  Widget _body(Map<String, dynamic> m, HomeState st, int tab) {
    final order = st.order;
    // الطلب الحالي بيملأ الشاشة: مفيش لستة ولا سكرول.
    if (tab == 0 && order != null && st.offer == null) {
      return Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            if (st.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  st.error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            Expanded(
              // طلب من كاش: بنعرضه، بس أزرار التسليم/الاستلام/التأكيد مقفولة
              // لحد أول رد حي من السيرفر.
              child: AbsorbPointer(
                absorbing: st.stale,
                child: Opacity(
                  // مقفول يعني مقفول في الشكل كمان: الزر الباهت أوضح من زر
                  // بيتضغط ومفيش حاجة بتحصل.
                  opacity: st.stale ? 0.55 : 1,
                  child: OrderPanel(
                    key: panelKey,
                    order: order,
                    repo: widget.orderRepo,
                    onChanged: context.read<HomeCubit>().load,
                  ),
                ),
              ),
            ),
            if (st.stale)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  kActionsLocked,
                  style: TextStyle(fontSize: 11, color: kMuted),
                ),
              ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: context.read<HomeCubit>().load,
      child: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          if (st.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(st.error!, style: const TextStyle(color: Colors.red)),
            ),
          switch (tab) {
            0 => HomeTab(panelKey: panelKey, orderRepo: widget.orderRepo),
            1 => WalletTab(
              historyPreview: widget.previewMe?['history'] as List?,
              historyRepo: widget.historyRepo,
            ),
            _ => AccountTab(me: m),
          },
        ],
      ),
    );
  }
}
