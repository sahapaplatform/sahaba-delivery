import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/links.dart';
import '../../../core/location/location_service.dart';
import '../domain/order_repo.dart';
import '../state/order_cubit.dart';
import 'code_box.dart';
import 'order_items.dart';
import 'order_steps.dart';
import 'pay_block.dart';

/// بانل الطلب المفتوح: استلام من التاجر، توصيل للعميل، إرجاع، وفشل.
/// الويدجت بيرسم [OrderState] بس؛ النداءات كلها في [OrderCubit].
class OrderPanel extends StatefulWidget {
  final Map<String, dynamic> order;
  final Future<void> Function() onChanged;

  /// بيتحقن fake في الاختبارات.
  final OrderRepo? repo;

  /// تسجيل الموقع — بيتحقن fake في الاختبارات.
  final Future<LocationSend> Function()? sendLocationFn;

  const OrderPanel({
    super.key,
    required this.order,
    required this.onChanged,
    this.repo,
    this.sendLocationFn,
  });

  @override
  State<OrderPanel> createState() => OrderPanelState();
}

class OrderPanelState extends State<OrderPanel> {
  final code = TextEditingController();
  late final OrderCubit _cubit = OrderCubit(
    order: widget.order,
    repo: widget.repo,
    onChanged: widget.onChanged,
    sendLocationFn: widget.sendLocationFn,
  );

  @override
  void didUpdateWidget(OrderPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cubit.setOrder(widget.order);
  }

  @override
  void dispose() {
    _cubit.close();
    code.dispose();
    super.dispose();
  }

  // ===== نداءات من شاشة الدعم (عبر الشل) =====

  /// العميل مردش / رفض الاستلام / عنوان غلط: المندوب بيختار السبب، وقاعدة الفشل
  /// كاملة والقرار للدعم. السبب لازم يبقى من [failReasons] — السيرفر بيرفض غيره،
  /// والسبب الناقص بيحمّل تكلفة الطلب على الشركة.
  Future<void> fail() async {
    if (_cubit.state.busy) return;
    var reason = await _pickFailReason();
    if (reason == null || !mounted) return;
    var outcome = await _cubit.fail(reason);
    // السيرفر ممكن يرفض السبب (سبب مش في القايمة أو نسخة قديمة من التطبيق):
    // منسيبش المندوب من غير تفسير — بنعيد الاختيار، والرسالة في البانل بتقول ليه.
    while (outcome == FailOutcome.reasonRequired && mounted) {
      reason = await _pickFailReason();
      if (reason == null || !mounted) return;
      outcome = await _cubit.fail(reason);
    }
  }

  /// نافذة اختيار السبب. بترجع كود السبب، أو null لو المندوب قفل.
  Future<String?> _pickFailReason() => showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(
          title: const Text(kFailReasonTitle),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(kFailBody),
            ),
            for (final r in failReasons)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, r),
                child: Text(kFailReasonLabels[r] ?? r),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c),
              child: const Text(kCancel),
            ),
          ],
        ),
      );

  /// مشكلة عند التاجر (مقفول، مش جاهز...): تبلّغ الدعم.
  Future<void> storeProblem() async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text(kProblemTitle),
        content: TextField(
          controller: note,
          maxLength: 200,
          decoration: const InputDecoration(hintText: kProblemHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text(kProblemCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text(kProblemSend),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _cubit.storeProblem(note.text.trim());
  }

  Future<void> _verify(String purpose) async {
    final ok = await _cubit.verify(purpose, code.text.trim());
    if (ok) code.clear();
  }

  Future<void> _return() async {
    final ok = await _cubit.returnOrder(code.text.trim());
    if (ok) code.clear();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: BlocConsumer<OrderCubit, OrderState>(
      listenWhen: (p, c) => c.info != null && p.info != c.info,
      listener: (context, st) async {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            content: Text(
              st.info!,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text(kOk),
              ),
            ],
          ),
        );
        if (context.mounted) _cubit.infoShown();
      },
      builder: (context, st) => LayoutBuilder(
        builder: (ctx, c) {
          final h = c.hasBoundedHeight ? c.maxHeight : 0.0;
          final k = h > 0 ? (h / 470).clamp(1.0, 1.5).toDouble() : 1.0;
          return MediaQuery(
            data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(k)),
            child: _card(ctx, st, h, k),
          );
        },
      ),
    ),
  );

  Widget _card(BuildContext context, OrderState st, double h, double k) {
    final o = st.order;
    final fill = h > 0;
    final failed = o['courier_failed_at'] != null;
    final pickedUp = o['pickup_verified_at'] != null;
    final atStore = o['arrived_store_at'] != null;
    final atCustomer = o['arrived_customer_at'] != null;
    final cash = o['payment_method'] == 'cash';
    // مبلغ التاجر: null مش صفر. على الطلبات الكاش بس، الحقل الناقص بيقفل الاستلام.
    final rawStore = o['pay_store_amount'];
    final storeAmount = num.tryParse('$rawStore') ?? 0;
    final storeUnknown = cash && num.tryParse('$rawStore') == null;
    final paidToStoreAmt =
        (num.tryParse(o['paid_to_store_amount']?.toString() ?? '') ??
                num.tryParse(st.payStore ?? '') ??
                0)
            .abs();
    final storeRefundedAmt =
        (num.tryParse(o['store_refund_amount']?.toString() ?? '') ?? 0).abs();

    // A block: when the card has a fixed height, every block gets the same height (flex),
    // with the same gap between all of them. Content shrinks to fit its block.
    Widget tile(Widget w, {int flex = 1, Color? bg}) {
      final box = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg ?? Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: bg == null ? kLine : Colors.transparent),
        ),
        child: fill
            ? LayoutBuilder(
                builder: (c, b) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: SizedBox(width: b.maxWidth, child: w),
                ),
              )
            : w,
      );
      return fill ? Expanded(flex: flex, child: box) : box;
    }

    Widget rowTile(List<Widget> kids) {
      final r = Row(
        crossAxisAlignment: fill
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < kids.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: kids[i]),
          ],
        ],
      );
      return fill ? Expanded(child: r) : r;
    }

    Widget btn(
      String t,
      VoidCallback f, {
      bool outlined = true,
      Color? color,
    }) => SizedBox(
      width: double.infinity,
      height: fill ? null : 40 * k,
      child: outlined
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: Size(48, 40 * k),
                foregroundColor: color,
                textStyle: const TextStyle(
                  fontFamily: kFontFamily,
                  fontFamilyFallback: kFontFallback,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: st.busy ? null : f,
              child: Text(t),
            )
          : FilledButton(
              style: FilledButton.styleFrom(minimumSize: Size(48, 40 * k)),
              onPressed: st.busy ? null : f,
              child: Text(t),
            ),
    );

    final items = (o['items'] as List?) ?? const [];
    final blocks = <Widget>[];
    if (failed) {
      blocks.addAll([
        tile(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                kOrderFailed,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.red,
                ),
              ),
              Text(storeNameLine('${o['store_name']}')),
              if (cash && paidToStoreAmt > 0)
                Text(
                  storeRefundedAmt > 0
                      ? storeRefunded(
                          money(storeRefundedAmt),
                          money(paidToStoreAmt),
                        )
                      : takeMoneyFromStore(money(paidToStoreAmt)),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.red,
                  ),
                ),
            ],
          ),
        ),
        rowTile([
          btn(
            kGoToStore,
            () => openMapsDirections(o['store_lat'], o['store_lng']),
          ),
          btn(kCallStore, () => openDialer(o['store_phone'])),
        ]),
        OrderCodeBox(
          controller: code,
          hint: kReturnCode,
          button: kReturnConfirmBtn,
          onGo: _return,
          k: k,
          fillMode: fill,
          busy: st.busy,
        ),
      ]);
    } else {
      if (items.isNotEmpty) {
        blocks.add(
          tile(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: orderItems(context, items),
            ),
            flex: 2,
          ),
        );
      }
      if (!pickedUp) {
        blocks.addAll([
          tile(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pickFromStore('${o['store_name']}'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                if ('${o['store_address'] ?? ''}'.isNotEmpty)
                  Text(
                    '${o['store_address']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kMuted, fontSize: 14),
                  ),
              ],
            ),
            flex: 2,
          ),
          tile(
            Text(
              storeUnknown
                  ? kStoreAmountUnknown
                  : (storeAmount > 0
                        ? payStoreAmount(money(rawStore))
                        : kNoPayStore),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: storeUnknown ? Colors.red.shade800 : kInk,
              ),
            ),
            bg: storeUnknown ? Colors.red.shade50 : kBrandTint,
          ),
          if (orderPayBlock(o, details: false) != null)
            tile(orderPayBlock(o, details: false)!, bg: Colors.green.shade50, flex: 2),
          tile(
            Row(
              children: [
                Icon(
                  o['status'] == 'ready'
                      ? Icons.check_circle
                      : Icons.hourglass_top,
                  color: o['status'] == 'ready'
                      ? Colors.green.shade800
                      : Colors.orange.shade800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    o['status'] == 'ready' ? kOrderReady : kOrderPreparing,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            bg: o['status'] == 'ready'
                ? Colors.green.shade100
                : Colors.orange.shade50,
          ),
          rowTile([
            btn(
              kStoreLocation,
              () => openMapsDirections(o['store_lat'], o['store_lng']),
            ),
            btn(kCallStore, () => openDialer(o['store_phone'])),
          ]),
          // صناديق الكود بتتعرض دايمًا: قبل كده كانت بتختفي لو السيرفر لسه مسجّلش
          // وصول المتجر، فالمندوب مكانش بيلاقي زرار استلام أصلاً ومش عارف السبب.
          if (!atStore)
            tile(
              _arrivalHint(kArrivalStoreHint, st.busy, _cubit.refreshLocation),
              bg: kWarnBg,
              flex: 2,
            ),
          OrderCodeBox(
            controller: code,
            hint: kPickupCode,
            button: kPickedUpBtn,
            onGo: () => _verify('pickup'),
            k: k,
            fillMode: fill,
            busy: st.busy,
            enabled: !storeUnknown,
            reason: storeUnknown ? kStoreAmountUnknownReason : null,
          ),
        ]);
      } else {
        final addr = [
          '${o['delivery_address'] ?? ''}',
          if ('${o['address_landmark'] ?? ''}'.isNotEmpty)
            landmarkLine('${o['address_landmark']}'),
          if ('${o['building_number'] ?? ''}'.isNotEmpty)
            buildingLine('${o['building_number']}'),
          if ('${o['floor_number'] ?? ''}'.isNotEmpty)
            floorLine('${o['floor_number']}'),
          if ('${o['apartment_number'] ?? ''}'.isNotEmpty)
            apartmentLine('${o['apartment_number']}'),
        ].where((s) => s.isNotEmpty).join(' · ');
        blocks.addAll([
          tile(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        deliverTo('${o['customer_name'] ?? ''}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if ('${o['customer_phone'] ?? ''}'.isNotEmpty)
                      Text(
                        '${o['customer_phone']}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: kMuted, fontSize: 14),
                      ),
                  ],
                ),
                Text(
                  addr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
                if ('${o['customer_notes'] ?? ''}'.isNotEmpty)
                  Text(
                    notesLine('${o['customer_notes']}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kMuted, fontSize: 14),
                  ),
              ],
            ),
            flex: 2,
          ),
          tile(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (paidToStoreAmt > 0)
                  Text(
                    paidToStore(money(paidToStoreAmt)),
                    style: const TextStyle(fontSize: 14),
                  ),
                Text(
                  cash
                      ? collectCash(
                          money(o['collect_from_customer'] ?? o['total']),
                        )
                      : kNothingToCollect,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            bg: kBrandTint,
          ),
          if (orderPayBlock(o, details: false) != null)
            tile(orderPayBlock(o, details: false)!, bg: Colors.green.shade50, flex: 2),
          rowTile([
            btn(
              kCustomerLocation,
              () => openMapsDirections(o['delivery_lat'], o['delivery_lng']),
            ),
            btn(kCallCustomer, () => openDialer(o['customer_phone'])),
          ]),
          if (!atCustomer)
            tile(
              _arrivalHint(
                kArrivalCustomerHint,
                st.busy,
                _cubit.refreshLocation,
              ),
              bg: kWarnBg,
              flex: 2,
            ),
          OrderCodeBox(
            controller: code,
            hint: kDeliveryCode,
            button: kDeliveredBtn,
            onGo: () => _verify('delivery'),
            k: k,
            fillMode: fill,
            busy: st.busy,
          ),
        ]);
      }
    }
    if (!failed && o['fail_pending'] == true) {
      blocks.insert(
        atCustomer ? blocks.length - 1 : blocks.length,
        tile(
          const Row(
            children: [
              Icon(Icons.hourglass_top, color: Colors.orange),
              SizedBox(width: 8),
              Text(
                kFailPending,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ],
          ),
          bg: Colors.orange.shade50,
        ),
      );
    } else if (!failed && o['fail_rejected_at'] != null) {
      blocks.insert(
        atCustomer ? blocks.length - 1 : blocks.length,
        tile(
          const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.red),
              SizedBox(width: 8),
              Text(
                kFailRejected,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ],
          ),
          bg: Colors.red.shade50,
        ),
      );
    }
    if (st.message != null) {
      blocks.add(
        Text(
          st.message!,
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final gap = fill ? 8.0 : 6.0;
    final header = Row(
      children: [
        Text(
          '#${o['order_number']}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 8),
        if (!failed) ...[
          stepChip(kStepPickup, done: pickedUp, current: !pickedUp),
          const SizedBox(width: 6),
          stepChip(kStepDelivery, done: false, current: pickedUp),
        ] else
          const Text(
            kFailedOrder,
            style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red),
          ),
      ],
    );
    final col = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        for (final b in blocks) ...[SizedBox(height: gap), b],
      ],
    );
    return Card(
      child: Padding(padding: EdgeInsets.all(fill ? 10 : 12), child: col),
    );
  }

  /// سطر «لسه مسجلناش وصولك» + زرار تحديث الموقع. الزرار في سطر لوحده عشان
  /// النص العربي ميتزنقش في عمود ضيق ويتقطع.
  Widget _arrivalHint(String text, bool busy, VoidCallback onRefresh) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_off, size: 18, color: kWarnIcon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kWarnText,
              ),
            ),
          ),
        ],
      ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          // الزرار مايسكتش: لو الكيوبت مشغول في دورة موقع شغالة بنقول للمندوب
          // إننا بنبعت دلوقتي، بدل ما الضغطة تتبخر.
          onPressed: () {
            if (!busy) return onRefresh();
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text(kSendingLocationNow)));
          },
          child: const Text(kRefreshLocation, style: TextStyle(fontSize: 13)),
        ),
      ),
    ],
  );
}
