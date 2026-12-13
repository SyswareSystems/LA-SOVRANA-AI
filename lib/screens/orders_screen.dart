import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'cart_screen.dart';

/// My orders: orders waiting for signal, then the app orders with their status (received, checked, confirmed).
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final st = context.read<AppState>();
      st.flushPending();
      st.refreshOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final showPrices = st.me?.showPrices != false;
    return Scaffold(
      appBar: AppBar(title: const Text('My orders'), backgroundColor: FwColors.blue),
      body: RefreshIndicator(
        onRefresh: () async {
          await st.flushPending();
          await st.refreshOrders();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 30),
          children: [
            for (final p in st.pending) _PendingCard(p: p),
            if (st.orders.isEmpty && st.pending.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 120),
                child: Column(children: [
                  Text('📦', style: TextStyle(fontSize: 60)),
                  SizedBox(height: 8),
                  Text('No orders yet', style: TextStyle(color: FwColors.muted, fontSize: 17)),
                ]),
              ),
            for (final o in st.orders)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                  onTap: () => _showOrder(context, o, showPrices),
                  title: Row(children: [
                    Text(o.orderNo, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const Spacer(),
                    StatusChip(o.status),
                  ]),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${o.lines.length} line(s)'
                      '${o.deliveryDate == null ? '' : ' · delivery ${dayFmt.format(o.deliveryDate!)}'}'
                      '${showPrices && o.total > 0 ? ' · ${money.format(o.total)}' : ''}'
                      '${o.syswareRef.isEmpty ? '' : '\nConfirmation ref ${o.syswareRef}'}',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showOrder(BuildContext context, AppOrder o, bool showPrices) {
    final st = context.read<AppState>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          children: [
            Row(children: [
              Text(o.orderNo, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              StatusChip(o.status),
            ]),
            const SizedBox(height: 6),
            Text([
              if (o.created != null) 'Placed ${dayFmt.format(o.created!)}',
              if (o.deliveryDate != null) 'delivery ${longDayFmt.format(o.deliveryDate!)}',
              if (o.placedBy.isNotEmpty) 'by ${o.placedBy}',
            ].join(' · '), style: const TextStyle(color: FwColors.muted)),
            const SizedBox(height: 14),
            _Timeline(status: o.status),
            if (o.statusNote.isNotEmpty && o.status != 'RECEIVED')
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(o.statusNote, style: const TextStyle(fontStyle: FontStyle.italic))),
            if (o.comment.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFFF7D6), borderRadius: BorderRadius.circular(12)),
                child: Text('Note: ${o.comment}'),
              ),
            const SizedBox(height: 12),
            for (final l in o.lines)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: FwColors.soft, child: Text(qtyText(l.qty), style: const TextStyle(fontWeight: FontWeight.w800, color: FwColors.deep))),
                title: Text(l.name.isEmpty ? l.code : l.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([
                  l.pack == 'SPLIT' ? (st.byId[l.itemId]?.packName('SPLIT') ?? 'Split') : (st.byId[l.itemId]?.packName('BOX') ?? 'Box'),
                  if (l.comment.isNotEmpty) l.comment,
                ].join(' · ')),
                trailing: showPrices && l.price > 0 ? Text(money.format(l.price * l.qty)) : null,
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: FwColors.orange),
              onPressed: () {
                st.loadIntoCart(o.lines.map((l) => CartLine(itemId: l.itemId, pack: l.pack, qty: l.qty, comment: l.comment)).toList(),
                    replace: st.cart.isEmpty, source: 'REORDER');
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
              },
              icon: const Icon(Icons.replay),
              label: const Text('Order again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final PendingOrder p;
  const _PendingCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final st = context.read<AppState>();
    final refused = p.error != null;
    final color = refused ? FwColors.red : FwColors.amber;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18), border: Border.all(color: color.withValues(alpha: 0.4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Saved ${dayFmt.format(p.created)}', style: const TextStyle(fontWeight: FontWeight.w800)),
          const Spacer(),
          StatusChip(refused ? 'REFUSED' : 'WAITING'),
        ]),
        const SizedBox(height: 6),
        Text('${p.lines.length} line(s)${refused ? '\n${p.error}' : ' · sent automatically when you have signal'}'),
        const SizedBox(height: 6),
        Row(children: [
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete this saved order?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (ok == true) st.deletePending(p);
            },
            child: const Text('Delete'),
          ),
          const Spacer(),
          if (refused)
            FilledButton(
              onPressed: () {
                st.editPending(p);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
              },
              child: const Text('Fix and send'),
            )
          else
            OutlinedButton(onPressed: () => st.flushPending(), child: const Text('Try now')),
        ]),
      ]),
    );
  }
}

/// Received > Checked > Confirmed
class _Timeline extends StatelessWidget {
  final String status;
  const _Timeline({required this.status});

  @override
  Widget build(BuildContext context) {
    if (status == 'CANCELLED' || status == 'FAILED') return StatusChip(status);
    final step = status == 'EXPORTED' ? 3 : status == 'ACCEPTED' ? 2 : 1;
    Widget dot(int n, String label) {
      final on = step >= n;
      return Expanded(
        child: Column(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(gradient: on ? FwColors.brand : null, color: on ? null : Colors.grey.shade300, shape: BoxShape.circle),
            child: Icon(on ? Icons.check : Icons.circle, size: on ? 18 : 8, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: on ? FontWeight.w700 : FontWeight.normal, color: on ? FwColors.deep : FwColors.muted)),
        ]),
      );
    }

    return Row(children: [dot(1, 'Received'), dot(2, 'Checked'), dot(3, 'Confirmed')]);
  }
}
