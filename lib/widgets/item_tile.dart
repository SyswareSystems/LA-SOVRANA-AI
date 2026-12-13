import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import 'common.dart';
import 'item_icon.dart';

/// One product: icon, name, size, Box / Split choice with price, favourite star, comment and quantity.
class ItemTile extends StatefulWidget {
  final Item item;
  final String source; // BROWSE, FAVOURITES, PAST, CHAT...
  final double? hintQty; // e.g. "last time 3"
  const ItemTile({super.key, required this.item, this.source = 'BROWSE', this.hintQty});

  @override
  State<ItemTile> createState() => _ItemTileState();
}

class _ItemTileState extends State<ItemTile> {
  late String pack;

  @override
  void initState() {
    super.initState();
    final st = context.read<AppState>();
    final it = widget.item;
    // Show the pack already in the basket, otherwise box.
    pack = st.qtyInCart(it.id, 'BOX') > 0 || !it.hasSplit
        ? it.defaultPack
        : (st.qtyInCart(it.id, 'SPLIT') > 0 ? 'SPLIT' : it.defaultPack);
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final it = widget.item;
    final qty = st.qtyInCart(it.id, pack);
    final line = st.line(it.id, pack);
    final fav = st.favourites.contains(it.id);
    final price = it.price(pack);
    final otherQty = st.qtyInCart(it.id, pack == 'BOX' ? 'SPLIT' : 'BOX');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: qty > 0 ? FwColors.purple.withValues(alpha: 0.5) : Colors.transparent, width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ItemIcon(name: it.name, category: it.category),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: FwColors.ink)),
                    const SizedBox(height: 2),
                    Wrap(spacing: 6, runSpacing: 2, children: [
                      Text(it.code, style: const TextStyle(color: FwColors.muted, fontSize: 12)),
                      if (it.sizeText != null) Text('· ${it.sizeText}', style: const TextStyle(color: FwColors.teal, fontSize: 12, fontWeight: FontWeight.w600)),
                      if (widget.hintQty != null && widget.hintQty! > 0)
                        Text('· last time ${qtyText(widget.hintQty!)}', style: const TextStyle(color: FwColors.orange, fontSize: 12)),
                    ]),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: fav ? 'Remove from favourites' : 'Add to favourites',
                onPressed: () => st.toggleFavourite(it.id),
                icon: Icon(fav ? Icons.star_rounded : Icons.star_outline_rounded, color: fav ? FwColors.amber : Colors.grey, size: 28),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (it.hasBox && it.hasSplit)
                _PackToggle(
                  pack: pack,
                  boxName: it.packName('BOX'),
                  splitName: it.packName('SPLIT'),
                  onChanged: (p) => setState(() => pack = p),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: FwColors.soft, borderRadius: BorderRadius.circular(20)),
                  child: Text(it.packName(pack), style: const TextStyle(fontWeight: FontWeight.w600, color: FwColors.deep)),
                ),
              const SizedBox(width: 8),
              if (st.me?.showPrices != false && price != null && price > 0)
                Expanded(
                  child: Text('${money.format(price)} / ${it.packName(pack).toLowerCase()}',
                      overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: FwColors.green)),
                )
              else
                const Spacer(),
              QtyStepper(
                qty: qty,
                onChanged: (q) {
                  st.setQty(it.id, pack, q);
                  if (q > 0 && line == null) st.setSource(st.cart.length <= 1 ? widget.source : st.cartSource);
                },
              ),
            ],
          ),
          if (qty > 0 || otherQty > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                if (otherQty > 0)
                  Text('+ ${qtyText(otherQty)} ${it.packName(pack == 'BOX' ? 'SPLIT' : 'BOX').toLowerCase()} in basket  ',
                      style: const TextStyle(fontSize: 12, color: FwColors.muted)),
                if (qty > 0)
                  InkWell(
                    onTap: () async {
                      final c = await askText(context, title: 'Note for ${it.name}', initial: line?.comment ?? '', hint: 'e.g. ripe, small size, no substitutes');
                      if (c != null && line != null) st.setComment(line, c);
                    },
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.chat_bubble_outline, size: 15, color: (line?.comment ?? '').isEmpty ? FwColors.muted : FwColors.pink),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text((line?.comment ?? '').isEmpty ? 'Add a note' : line!.comment,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: (line?.comment ?? '').isEmpty ? FwColors.muted : FwColors.pink, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}

class _PackToggle extends StatelessWidget {
  final String pack;
  final String boxName;
  final String splitName;
  final ValueChanged<String> onChanged;
  const _PackToggle({required this.pack, required this.boxName, required this.splitName, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget seg(String value, String label) {
      final on = pack == value;
      return GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: on ? FwColors.brand : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label, style: TextStyle(color: on ? Colors.white : FwColors.deep, fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: FwColors.soft, borderRadius: BorderRadius.circular(22)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [seg('BOX', boxName), seg('SPLIT', splitName)]),
    );
  }
}
