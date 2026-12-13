import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'cart_screen.dart';

/// Card 2: the customer's app orders of the last 2 weeks. Tap one to put it in the basket, change it and send.
class ReorderScreen extends StatefulWidget {
  const ReorderScreen({super.key});
  @override
  State<ReorderScreen> createState() => _ReorderScreenState();
}

class _ReorderScreenState extends State<ReorderScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppState>().refreshOrders());
  }

  Future<void> _reorder(AppOrder o, {required bool replace}) async {
    final st = context.read<AppState>();
    if (replace && st.cart.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace your basket?'),
          content: const Text('Your basket already has products. Replace them with this order, or add this order to them?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Add to basket')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Replace')),
          ],
        ),
      );
      if (ok == null) return;
      replace = ok;
    }
    st.loadIntoCart(
      o.lines.map((l) => CartLine(itemId: l.itemId, pack: l.pack, qty: l.qty, comment: l.comment)).toList(),
      replace: replace,
      source: 'REORDER',
    );
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final orders = st.orders.where((o) => o.lines.isNotEmpty).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Reorder'), backgroundColor: FwColors.orange),
      body: RefreshIndicator(
        onRefresh: st.refreshOrders,
        child: orders.isEmpty
            ? ListView(children: const [
                SizedBox(height: 120),
                Center(child: Text('🔁', style: TextStyle(fontSize: 60))),
                SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text('Orders you place in the app show here for ${AppConfig.reorderDays} days, ready to send again.',
                      textAlign: TextAlign.center, style: TextStyle(color: FwColors.muted, fontSize: 16)),
                ),
              ])
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 30),
                itemCount: orders.length,
                itemBuilder: (_, i) {
                  final o = orders[i];
                  final preview = o.lines.take(4).map((l) => '${qtyText(l.qty)} × ${l.name}').join('\n');
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        decoration: BoxDecoration(
                          gradient: FwColors.card(const Color(0xFFFFEDD5), const Color(0xFFFFF7ED)),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(o.orderNo, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                              Text(
                                  '${o.created == null ? '' : dayFmt.format(o.created!)}'
                                  '${o.deliveryDate == null ? '' : '  ·  delivery ${dayFmt.format(o.deliveryDate!)}'}',
                                  style: const TextStyle(color: FwColors.muted, fontSize: 12.5)),
                            ]),
                          ),
                          StatusChip(o.status),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                        child: Text(preview + (o.lines.length > 4 ? '\n+ ${o.lines.length - 4} more' : ''), style: const TextStyle(height: 1.4)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        child: Row(children: [
                          TextButton.icon(
                            onPressed: () => _reorder(o, replace: false),
                            icon: const Icon(Icons.add_shopping_cart),
                            label: const Text('Add to basket'),
                          ),
                          const Spacer(),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: FwColors.orange),
                            onPressed: () => _reorder(o, replace: true),
                            icon: const Icon(Icons.edit_note),
                            label: const Text('Reorder & edit'),
                          ),
                        ]),
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}
