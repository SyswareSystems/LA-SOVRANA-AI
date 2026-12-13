import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/delivery.dart';
import '../widgets/item_icon.dart';
import '../widgets/item_tile.dart';
import 'cart_screen.dart';

enum BrowseMode { all, favourites, past }

/// Card 1: every product by category, with search. Also used for Favourites and Bought before.
class BrowseScreen extends StatefulWidget {
  final BrowseMode mode;
  const BrowseScreen({super.key, this.mode = BrowseMode.all});
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _category; // null = all

  String get _title => switch (widget.mode) {
        BrowseMode.favourites => 'Favourites',
        BrowseMode.past => 'Bought before',
        BrowseMode.all => 'Browse & order',
      };

  String get _source => switch (widget.mode) {
        BrowseMode.favourites => 'FAVOURITES',
        BrowseMode.past => 'PAST',
        BrowseMode.all => 'BROWSE',
      };

  Color get _color => switch (widget.mode) {
        BrowseMode.favourites => FwColors.amber,
        BrowseMode.past => FwColors.teal,
        BrowseMode.all => FwColors.purple,
      };

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final lastQty = {for (final m in st.myItems) m.itemId: m.lastQty};

    // Which products to show
    List<Item> base = switch (widget.mode) {
      BrowseMode.favourites => st.favouriteItems,
      BrowseMode.past => st.pastItems,
      BrowseMode.all => st.items,
    };
    List<Item> shown;
    if (_query.trim().isNotEmpty) {
      final ids = base.map((e) => e.id).toSet();
      shown = st.matcher.search(_query, limit: 200).where((i) => ids.contains(i.id)).toList();
    } else {
      shown = _category == null ? base : base.where((i) => i.category == _category).toList();
    }
    final cats = widget.mode == BrowseMode.all
        ? st.categories
        : (base.map((e) => e.category).toSet().toList()..sort()).map((c) => Category(c, base.where((i) => i.category == c).length)).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _color,
        title: Text(_title),
        actions: [
          if (st.cart.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                icon: Badge(label: Text('${st.cartCount}'), child: const Icon(Icons.shopping_basket)),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: _color,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search products or codes',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() {
                          _search.clear();
                          _query = '';
                        })),
              ),
             ),
             const SizedBox(height: 8),
             const DeliveryChip(light: true),
            ]),
          ),
          if (cats.length > 1 && _query.isEmpty)
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                children: [
                  _CatChip(label: 'All', emoji: '✨', count: base.length, selected: _category == null, color: _color,
                      onTap: () => setState(() => _category = null)),
                  for (final c in cats)
                    _CatChip(
                      label: c.name,
                      emoji: ItemIcon.pick('', c.name).$1,
                      count: c.count,
                      selected: _category == c.name,
                      color: _color,
                      onTap: () => setState(() => _category = c.name),
                    ),
                ],
              ),
            ),
          Expanded(
            child: st.items.isEmpty
                ? _Empty(
                    emoji: '📦',
                    text: st.syncing ? 'Loading products...' : 'No products yet. Pull down on the home screen to refresh.',
                  )
                : shown.isEmpty
                    ? _Empty(
                        emoji: widget.mode == BrowseMode.favourites ? '⭐' : '🔍',
                        text: widget.mode == BrowseMode.favourites && _query.isEmpty
                            ? 'No favourites yet. Tap the star on any product to add it here.'
                            : widget.mode == BrowseMode.past && _query.isEmpty
                                ? 'No past orders found yet.'
                                : 'Nothing found for "$_query".',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 4, bottom: 100),
                        itemCount: shown.length,
                        itemBuilder: (_, i) => ItemTile(
                          key: ValueKey(shown[i].id),
                          item: shown[i],
                          source: _source,
                          hintQty: widget.mode == BrowseMode.past ? lastQty[shown[i].id] : null,
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: st.cart.isEmpty ? null : _CartBar(color: _color),
    );
  }
}

class _CatChip extends StatelessWidget {
  final String label;
  final String emoji;
  final int count;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _CatChip({required this.label, required this.emoji, required this.count, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: color,
          labelStyle: TextStyle(color: selected ? Colors.white : FwColors.ink, fontWeight: FontWeight.w600),
          avatar: Text(emoji),
          showCheckmark: false,
          label: Text('$label ($count)'),
        ),
      );
}

class _Empty extends StatelessWidget {
  final String emoji;
  final String text;
  const _Empty({required this.emoji, required this.text});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: FwColors.muted, fontSize: 16)),
          ]),
        ),
      );
}

/// Bottom bar: basket count and total, opens the basket.
class _CartBar extends StatelessWidget {
  final Color color;
  const _CartBar({required this.color});

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
          child: Row(children: [
            const Icon(Icons.shopping_basket),
            const SizedBox(width: 10),
            Text('${st.cartCount} item(s)'),
            const Spacer(),
            if (st.me?.showPrices != false && st.cartTotal > 0) Text(money.format(st.cartTotal)),
            const SizedBox(width: 8),
            const Text('Review'),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}
