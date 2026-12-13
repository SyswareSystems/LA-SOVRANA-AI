import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/delivery.dart';
import 'browse_screen.dart';
import 'cart_screen.dart';
import 'chat_screen.dart';
import 'orders_screen.dart';
import 'reorder_screen.dart';

/// Home: colourful cards, one for each way to order.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final me = st.me;
    final waiting = st.pending.where((p) => p.error == null).length;
    final refused = st.pending.where((p) => p.error != null).length;
    final openOrders = st.orders.where((o) => o.status == 'RECEIVED' || o.status == 'ACCEPTED').length;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => st.syncAll(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _Header(st: st)),
            if (!st.online || waiting > 0 || refused > 0)
              SliverToBoxAdapter(
                child: _Banner(
                  color: refused > 0 ? FwColors.red : FwColors.amber,
                  icon: refused > 0 ? Icons.error_outline : Icons.cloud_off,
                  text: refused > 0
                      ? '$refused saved order(s) could not be sent. Tap to fix.'
                      : waiting > 0
                          ? '$waiting order(s) saved on your phone. They are sent as soon as you have signal.'
                          : 'No signal. You can still build your order; it is sent when you are back online.',
                  onTap: () => _open(context, const OrdersScreen()),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.98,
                children: [
                  GradientCard(
                    title: 'Browse & order',
                    subtitle: 'All products by category, box or split',
                    emoji: '🛒',
                    gradient: FwColors.card(FwColors.pink, FwColors.purple),
                    onTap: () => _open(context, const BrowseScreen()),
                  ),
                  GradientCard(
                    title: 'Reorder',
                    subtitle: 'Your app orders of the last 2 weeks',
                    emoji: '🔁',
                    gradient: FwColors.card(const Color(0xFFFB923C), const Color(0xFFEA580C)),
                    onTap: () => _open(context, const ReorderScreen()),
                  ),
                  GradientCard(
                    title: 'Quick chat',
                    subtitle: 'Type, search or say it, like WhatsApp',
                    emoji: '💬',
                    gradient: FwColors.card(const Color(0xFF34D399), const Color(0xFF059669)),
                    onTap: () => _open(context, const ChatScreen()),
                  ),
                  GradientCard(
                    title: 'Favourites',
                    subtitle: 'The products you starred',
                    emoji: '⭐',
                    badge: st.favourites.isEmpty ? null : '${st.favourites.length}',
                    gradient: FwColors.card(const Color(0xFFFBBF24), const Color(0xFFF59E0B)),
                    onTap: () => _open(context, const BrowseScreen(mode: BrowseMode.favourites)),
                  ),
                  GradientCard(
                    title: 'Bought before',
                    subtitle: 'Products you order most',
                    emoji: '📋',
                    gradient: FwColors.card(const Color(0xFF2DD4BF), const Color(0xFF0D9488)),
                    onTap: () => _open(context, const BrowseScreen(mode: BrowseMode.past)),
                  ),
                  GradientCard(
                    title: 'My orders',
                    subtitle: 'Status and confirmations',
                    emoji: '📦',
                    badge: openOrders > 0 ? '$openOrders' : null,
                    gradient: FwColors.card(const Color(0xFF60A5FA), const Color(0xFF2563EB)),
                    onTap: () => _open(context, const OrdersScreen()),
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(child: _ContactCard(st: st)),
            const SliverToBoxAdapter(child: SizedBox(height: 90)),
          ],
        ),
      ),
      floatingActionButton: st.cart.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: FwColors.purple,
              foregroundColor: Colors.white,
              onPressed: () => _open(context, const CartScreen()),
              icon: Badge(label: Text('${st.cartCount}'), child: const Icon(Icons.shopping_basket)),
              label: Text(me?.showPrices != false && st.cartTotal > 0 ? 'Basket · ${money.format(st.cartTotal)}' : 'Basket'),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  final AppState st;
  const _Header({required this.st});

  @override
  Widget build(BuildContext context) {
    final me = st.me;
    final earliest = st.cartDelivery ?? (me?.deliveryDates.isNotEmpty == true ? me!.deliveryDates.first : me?.earliestDelivery);
    return Container(
      decoration: const BoxDecoration(
        gradient: FwColors.brand,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 12, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Image.asset('assets/logo.png'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(st.companyName.isEmpty ? 'La Sovrana' : st.companyName,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                  Text(me?.customerName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                ]),
              ),
              if (st.syncing)
                const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
              else
                IconButton(onPressed: () => st.syncAll(), icon: const Icon(Icons.refresh, color: Colors.white), tooltip: 'Refresh'),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (v) async {
                  if (v == 'prices') await st.syncAll(refreshPrices: true);
                  if (v == 'privacy') await launchUrl(Uri.parse('https://app.flowares.com/Privacy.aspx'), mode: LaunchMode.externalApplication);
                  if (v == 'terms') await launchUrl(Uri.parse('https://app.flowares.com/Terms.aspx'), mode: LaunchMode.externalApplication);
                  if (v == 'delete' && context.mounted) await _deleteAccount(context, st);
                  if (v == 'logout') {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Sign out?'),
                        content: const Text('Your basket and saved orders on this phone will be removed.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
                        ],
                      ),
                    );
                    if (ok == true) await st.logout();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(enabled: false, child: Text('Signed in as ${me?.displayName ?? ''}')),
                  const PopupMenuItem(value: 'prices', child: Text('Refresh products and prices')),
                  const PopupMenuItem(value: 'privacy', child: Text('Privacy policy')),
                  const PopupMenuItem(value: 'terms', child: Text('Terms of use')),
                  const PopupMenuItem(value: 'logout', child: Text('Sign out')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete my account', style: TextStyle(color: FwColors.red))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Hi ${me?.displayName ?? ''} 👋', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
          if ((me?.welcome ?? '').isNotEmpty)
            Text(me!.welcome, style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
          const SizedBox(height: 12),
          InkWell(
           borderRadius: BorderRadius.circular(14),
           onTap: () => pickDelivery(context),
           child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.local_shipping_outlined, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  earliest == null
                      ? 'Order before ${me?.cutoff ?? '22:00'} for next-day delivery'
                      : 'Delivery: ${dayFmt.format(earliest)} · order before ${me?.cutoff ?? '22:00'}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.edit_calendar, color: Colors.white, size: 18),
            ]),
           ),
          ),
        ],
      ),
    );
  }
}

/// Asks the supplier to delete this login and its data (Google Play requirement). Opens a ready e-mail,
/// signs the phone out and removes everything stored on it.
Future<void> _deleteAccount(BuildContext context, AppState st) async {
  final me = st.me;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete my account?'),
      content: const Text('We will send a deletion request for this login and its personal data. '
          'It is completed within 30 days (order records the law requires us to keep are kept). '
          'This phone will be signed out and its saved data removed.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: FwColors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Request deletion')),
      ],
    ),
  );
  if (ok != true) return;
  final to = (me?.email.isNotEmpty ?? false) ? me!.email : 'info@syswares.co.uk';
  final body = 'Please delete my La Sovrana Orders account and personal data.\n\n'
      'User name: ${me?.userName ?? ''}\nName: ${me?.displayName ?? ''}\nCustomer: ${me?.customerName ?? ''}\n'
      'Company code: ${st.companyCode}\nRequested: ${DateTime.now().toIso8601String().substring(0, 16)}';
  final uri = Uri(scheme: 'mailto', path: to, query: 'subject=${Uri.encodeComponent('Delete my account - ${me?.userName ?? ''}')}&body=${Uri.encodeComponent(body)}');
  var sent = false;
  try {
    sent = await launchUrl(uri);
  } catch (_) {}
  if (!sent) {
    st.toast('Please e-mail $to to ask for your account to be deleted.', error: true);
    return;
  }
  await st.logout();
  st.toast('Deletion request ready to send. This phone has been signed out.');
}

class _Banner extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const _Banner({required this.color, required this.icon, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Material(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Icon(icon, color: color),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        ),
      );
}

class _ContactCard extends StatelessWidget {
  final AppState st;
  const _ContactCard({required this.st});

  @override
  Widget build(BuildContext context) {
    final me = st.me;
    if (me == null || (me.phone.isEmpty && me.email.isEmpty)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: FwColors.card(const Color(0xFFA78BFA), FwColors.deep),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(children: [
          const Text('📞', style: TextStyle(fontSize: 30)),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Need help?', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
              Text('Call or email us about your order', style: TextStyle(color: Colors.white70)),
            ]),
          ),
          if (me.phone.isNotEmpty)
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: FwColors.deep),
              onPressed: () => launchUrl(Uri(scheme: 'tel', path: me.phone)),
              icon: const Icon(Icons.call),
            ),
          if (me.email.isNotEmpty)
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: FwColors.deep),
              onPressed: () => launchUrl(Uri(scheme: 'mailto', path: me.email, query: 'subject=Order help - ${me.customerName}')),
              icon: const Icon(Icons.email_outlined),
            ),
        ]),
      ),
    );
  }
}
