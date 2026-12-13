import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/delivery.dart';
import '../widgets/item_icon.dart';

/// Review the basket: change quantities, box/split and notes, pick the delivery day, add an order note, send.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final TextEditingController _note;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: context.read<AppState>().cartComment);
  }

  Future<void> _send() async {
    final st = context.read<AppState>();
    st.setCartComment(_note.text);
    setState(() => _sending = true);
    try {
      final r = await st.sendOrder();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Text(r == SendResult.sent ? '🎉' : '📶', style: const TextStyle(fontSize: 46)),
          title: Text(r == SendResult.sent ? 'Order sent!' : 'Order saved'),
          content: Text(r == SendResult.sent
              ? 'Thank you. We have your order${st.orders.isNotEmpty ? ' (${st.orders.first.orderNo})' : ''}. '
                  'You will get a notification when it is confirmed.'
              : 'There is no signal right now. Your order is saved on this phone and will be sent automatically as soon as you are back online.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
        ),
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      st.toast(e.message, error: true);
      if (e.message.contains('cut-off') || e.message.contains('deliver')) await st.syncAll(quiet: true);
    } catch (e) {
      st.toast(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final me = st.me;
    final dates = me?.deliveryDates ?? const <DateTime>[];
    final showPrices = me?.showPrices != false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your basket'),
        actions: [
          if (st.cart.isNotEmpty)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Empty the basket?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Empty')),
                    ],
                  ),
                );
                if (ok == true) st.clearCart();
              },
              child: const Text('Empty', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: st.cart.isEmpty
          ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('🧺', style: TextStyle(fontSize: 60)),
              SizedBox(height: 8),
              Text('Your basket is empty', style: TextStyle(fontSize: 18, color: FwColors.muted)),
            ]))
          : ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                for (final l in List<CartLine>.from(st.cart)) _CartLineTile(line: l, showPrices: showPrices),
                const SizedBox(height: 8),
                _Section(
                  title: 'Delivery day',
                  icon: Icons.local_shipping_outlined,
                  child: dates.isEmpty
                      ? Text(st.cartDelivery == null ? 'Next available day' : longDayFmt.format(st.cartDelivery!))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final d in dates.take(6))
                              ChoiceChip(
                                selected: st.cartDelivery != null && _same(d, st.cartDelivery!),
                                onSelected: (_) => st.setDelivery(d),
                                selectedColor: FwColors.purple,
                                showCheckmark: false,
                                labelStyle: TextStyle(
                                    color: st.cartDelivery != null && _same(d, st.cartDelivery!) ? Colors.white : FwColors.ink,
                                    fontWeight: FontWeight.w600),
                                label: Text(d == dates.first ? 'Next · ${dayFmt.format(d)}' : dayFmt.format(d)),
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.edit_calendar, size: 18, color: FwColors.purple),
                              label: Text(st.cartDelivery != null && !dates.take(6).any((d) => _same(d, st.cartDelivery!))
                                  ? dayFmt.format(st.cartDelivery!)
                                  : 'Other day'),
                              onPressed: () => pickDelivery(context),
                            ),
                          ],
                        ),
                  footer: 'Order before ${me?.cutoff ?? '22:00'} for the next delivery day.',
                ),
                _Section(
                  title: 'Note for the whole order',
                  icon: Icons.sticky_note_2_outlined,
                  child: TextField(
                    controller: _note,
                    maxLines: 3,
                    maxLength: 500,
                    onChanged: st.setCartComment,
                    decoration: const InputDecoration(hintText: 'e.g. deliver to the back door before 7am', fillColor: FwColors.soft),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: st.cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10)]),
                child: Row(children: [
                  Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${st.cartCount} line(s)', style: const TextStyle(color: FwColors.muted)),
                    if (showPrices && st.cartTotal > 0)
                      Text(money.format(st.cartTotal), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: FwColors.ink)),
                    if (showPrices && st.cartTotal > 0) const Text('estimate, before VAT', style: TextStyle(fontSize: 11, color: FwColors.muted)),
                  ]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: FwColors.green, padding: const EdgeInsets.symmetric(vertical: 16)),
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send),
                      label: const Text('Send order'),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }

  static bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _CartLineTile extends StatelessWidget {
  final CartLine line;
  final bool showPrices;
  const _CartLineTile({required this.line, required this.showPrices});

  @override
  Widget build(BuildContext context) {
    final st = context.read<AppState>();
    final it = st.byId[line.itemId];
    if (it == null) return const SizedBox.shrink();
    final price = it.price(line.pack) ?? 0;
    return Dismissible(
      key: ValueKey(line.key),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: FwColors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => st.removeLine(line),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          Row(children: [
            ItemIcon(name: it.name, category: it.category, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(it.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text([it.code, if (it.sizeText != null) it.sizeText!].join(' · '), style: const TextStyle(fontSize: 12, color: FwColors.muted)),
              ]),
            ),
            if (showPrices && price > 0)
              Text(money.format(price * line.qty), style: const TextStyle(fontWeight: FontWeight.w800, color: FwColors.green)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            if (it.hasBox && it.hasSplit)
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(value: 'BOX', label: Text(it.packName('BOX'))),
                  ButtonSegment(value: 'SPLIT', label: Text(it.packName('SPLIT'))),
                ],
                selected: {line.pack},
                onSelectionChanged: (s) => st.switchPack(line, s.first),
              )
            else
              Text(it.packName(line.pack), style: const TextStyle(fontWeight: FontWeight.w600, color: FwColors.deep)),
            const Spacer(),
            QtyStepper(qty: line.qty, compact: true, onChanged: (q) => st.setQty(line.itemId, line.pack, q)),
          ]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
              onPressed: () async {
                final c = await askText(context, title: 'Note for ${it.name}', initial: line.comment, hint: 'e.g. ripe, small size');
                if (c != null) st.setComment(line, c);
              },
              icon: Icon(Icons.chat_bubble_outline, size: 16, color: line.comment.isEmpty ? FwColors.muted : FwColors.pink),
              label: Text(line.comment.isEmpty ? 'Add a note' : line.comment,
                  style: TextStyle(color: line.comment.isEmpty ? FwColors.muted : FwColors.pink, fontWeight: FontWeight.w600)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final String? footer;
  const _Section({required this.title, required this.icon, required this.child, this.footer});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: FwColors.purple),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
          const SizedBox(height: 10),
          child,
          if (footer != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(footer!, style: const TextStyle(color: FwColors.muted, fontSize: 12.5))),
        ]),
      );
}
