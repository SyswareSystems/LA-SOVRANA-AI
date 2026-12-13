import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/delivery.dart';
import '../widgets/item_icon.dart';
import 'cart_screen.dart';

/// One bubble in the chat.
class _Msg {
  final bool mine;
  final String? text;
  final List<ParsedLine>? lines; // a "lines to confirm" card
  final String? sourceText; // what was read (for "Smart read" of a phone-read card)
  bool done = false; // lines card already added
  final int? cartItemId; // a live basket line: pack and quantity can be changed in the chat
  String cartPack;
  final DateTime time = DateTime.now();
  _Msg({required this.mine, this.text, this.lines, this.sourceText, this.cartItemId, this.cartPack = 'BOX'});
}

/// Card 3: order like a WhatsApp chat.
///  - type a product: suggestions appear, tap one to add it
///  - or type the whole order ("2 box tomatoes, 5kg onions") and send: the phone reads it; "Smart read" asks the AI
///  - or hold the mic: a voice note is read by the AI
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [];
  final _recorder = AudioRecorder();
  bool _recording = false;
  bool _thinking = false;
  int _seconds = 0;
  Timer? _recTimer;
  String? _recPath;

  @override
  void initState() {
    super.initState();
    final st = context.read<AppState>();
    _msgs.add(_Msg(
      mine: false,
      text: 'Hi ${st.me?.displayName ?? ''}! 👋\n'
          'Type a product and tap it to add, or write your whole order like:\n'
          '"2 box tomatoes, 5kg red onions, 3 lemons"\n'
          '${st.me?.allowAi != false ? 'Or tap 🎤 and say it.' : ''}',
    ));
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _recTimer?.cancel();
    _recorder.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _add(_Msg m) {
    setState(() => _msgs.add(m));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  // ---------- Typed ----------

  /// Adds 1 of the chosen pack (Box or Kg...) and shows a card where the pack and quantity can still be changed.
  void _tapSuggestion(Item it, String pack) {
    final st = context.read<AppState>();
    st.addQty(it.id, pack, 1);
    st.setSource('CHAT');
    _input.clear();
    _add(_Msg(mine: true, text: '${it.name} · ${it.packName(pack)}'));
    _add(_Msg(mine: false, cartItemId: it.id, cartPack: pack));
  }

  void _sendText() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final st = context.read<AppState>();
    _input.clear();
    _add(_Msg(mine: true, text: text));
    final lines = st.matcher.read(text);
    if (lines.isEmpty) {
      _add(_Msg(mine: false, text: 'Sorry, I could not find those products. Try another word, or use Smart read.', sourceText: text, lines: const []));
      return;
    }
    _add(_Msg(mine: false, lines: lines, sourceText: text));
  }

  Future<void> _smartRead(String text) async {
    final st = context.read<AppState>();
    setState(() => _thinking = true);
    try {
      final r = await st.smartRead(text: text);
      _add(r.lines.isEmpty
          ? _Msg(mine: false, text: 'Smart read did not find any products in that message.')
          : _Msg(mine: false, lines: r.lines));
    } on OfflineException {
      _add(_Msg(mine: false, text: '📶 No signal. Smart read needs the internet; the products found on your phone are above.'));
    } catch (e) {
      _add(_Msg(mine: false, text: '⚠️ $e'));
    } finally {
      if (mounted) setState(() => _thinking = false);
    }
  }

  // ---------- Voice ----------

  Future<void> _startRecording() async {
    if (_recording || _thinking) return;
    final st = context.read<AppState>();
    if (!await _recorder.hasPermission()) {
      st.toast('Please allow the microphone to send voice notes.', error: true);
      return;
    }
    final dir = await getTemporaryDirectory();
    _recPath = '${dir.path}${Platform.pathSeparator}voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 16000, numChannels: 1), path: _recPath!);
    setState(() {
      _recording = true;
      _seconds = 0;
    });
    _recTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _seconds++);
      if (_seconds >= 120) _stopRecording(send: true);
    });
  }

  Future<void> _stopRecording({required bool send}) async {
    if (!_recording) return;
    _recTimer?.cancel();
    final path = await _recorder.stop();
    final secs = _seconds;
    setState(() => _recording = false);
    if (!send || path == null) return;
    if (secs < 1) {
      if (mounted) context.read<AppState>().toast('That was too short. Tap the mic, speak, then tap send.');
      return;
    }
    final file = File(path);
    final bytes = await file.readAsBytes();
    try {
      await file.delete();
    } catch (_) {}
    _add(_Msg(mine: true, text: '🎤 Voice note (${secs}s)'));
    if (!mounted) return;
    final st = context.read<AppState>();
    setState(() => _thinking = true);
    try {
      final r = await st.smartRead(audio: bytes, mime: 'audio/mp4');
      if ((r.transcript ?? '').isNotEmpty) _add(_Msg(mine: false, text: '📝 "${r.transcript}"'));
      _add(r.lines.isEmpty ? _Msg(mine: false, text: 'I could not find products in the voice note. Please try again or type them.') : _Msg(mine: false, lines: r.lines));
      st.setSource('VOICE');
    } on OfflineException {
      _add(_Msg(mine: false, text: '📶 No signal. Voice notes need the internet. You can type the order instead.'));
    } catch (e) {
      _add(_Msg(mine: false, text: '⚠️ $e'));
    } finally {
      if (mounted) setState(() => _thinking = false);
    }
  }

  // ---------- Lines card ----------

  void _addLines(_Msg m) {
    final st = context.read<AppState>();
    var n = 0;
    for (final l in m.lines!) {
      if (!l.selected || l.itemId == null || l.qty <= 0 || st.byId[l.itemId] == null) continue;
      st.addQty(l.itemId!, l.pack, l.qty);
      if (l.comment.isNotEmpty) {
        final line = st.line(l.itemId!, l.pack);
        if (line != null && line.comment.isEmpty) st.setComment(line, l.comment);
      }
      n++;
    }
    if (st.cartSource != 'VOICE') st.setSource('CHAT');
    setState(() => m.done = true);
    _add(_Msg(mine: false, text: n == 0 ? 'Nothing was added.' : '✅ $n product(s) added. Anything else? When you are ready tap "Review & send".'));
  }

  Future<Item?> _pickProduct(String initial) => showModalBottomSheet<Item>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _ProductPicker(initial: initial),
      );

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final typed = _input.text.trim();
    final suggestions = typed.length >= 2 && !typed.contains(',') && !typed.contains('\n') ? st.matcher.search(typed, limit: 6) : <Item>[];

    return Scaffold(
      backgroundColor: FwColors.chatBg,
      appBar: AppBar(
        backgroundColor: FwColors.chatBar,
        titleSpacing: 0,
        title: Row(children: [
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Image.asset('assets/logo.png'),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(st.companyName.isEmpty ? 'La Sovrana' : st.companyName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text(_thinking ? 'reading...' : (st.online ? 'online · quick order' : 'offline'), style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ]),
        ]),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
            icon: Badge(isLabelVisible: st.cart.isNotEmpty, label: Text('${st.cartCount}'), child: const Icon(Icons.shopping_basket)),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: FwColors.chatBar.withValues(alpha: 0.92),
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
            child: const Align(alignment: Alignment.centerLeft, child: DeliveryChip(light: true)),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              itemCount: _msgs.length + (_thinking ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == _msgs.length) return const _Bubble(mine: false, child: Text('...', style: TextStyle(fontSize: 22, letterSpacing: 2)));
                final m = _msgs[i];
                if (m.cartItemId != null) return _cartCard(m, st);
                if (m.lines != null && m.lines!.isNotEmpty) return _linesCard(m, st);
                return _Bubble(
                  mine: m.mine,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.text ?? '', style: const TextStyle(fontSize: 15.5)),
                    if (m.sourceText != null && st.me?.allowAi != false)
                      TextButton.icon(
                        onPressed: _thinking ? null : () => _smartRead(m.sourceText!),
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('Smart read'),
                      ),
                  ]),
                );
              },
            ),
          ),
          if (suggestions.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 230),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10)],
              ),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final it in suggestions)
                    ListTile(
                      dense: true,
                      leading: ItemIcon(name: it.name, category: it.category, size: 34),
                      title: Text(it.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text([it.code, it.packName(it.defaultPack), if (it.sizeText != null) it.sizeText!].join(' · ')),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (it.hasBox) _packButton(it, 'BOX'),
                        if (it.hasBox && it.hasSplit) const SizedBox(width: 6),
                        if (it.hasSplit) _packButton(it, 'SPLIT'),
                      ]),
                      onTap: it.hasBox && it.hasSplit ? null : () => _tapSuggestion(it, it.defaultPack),
                    ),
                ],
              ),
            ),
          _inputBar(st),
          if (st.cart.isNotEmpty)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: FwColors.chatBar, minimumSize: const Size.fromHeight(48)),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                  icon: const Icon(Icons.shopping_basket),
                  label: Text('Review & send · ${st.cartCount} item(s)${st.me?.showPrices != false && st.cartTotal > 0 ? ' · ${money.format(st.cartTotal)}' : ''}'),
                ),
              ),
            )
          else
            const SafeArea(top: false, child: SizedBox(height: 4)),
        ],
      ),
    );
  }

  Widget _packButton(Item it, String pack) => SizedBox(
        height: 32,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: pack == 'BOX' ? FwColors.chatBar : FwColors.chatSend,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            minimumSize: const Size(0, 32),
            textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          onPressed: () => _tapSuggestion(it, pack),
          child: Text('+ ${it.packName(pack)}'),
        ),
      );

  /// The product just added: change Box/Kg and quantity here, before the review.
  Widget _cartCard(_Msg m, AppState st) {
    final it = st.byId[m.cartItemId];
    if (it == null) return const SizedBox.shrink();
    final line = st.line(it.id, m.cartPack);
    final qty = line?.qty ?? 0;
    final price = it.price(m.cartPack);
    return _Bubble(
      mine: false,
      wide: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ItemIcon(name: it.name, category: it.category, size: 34),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(qty > 0 ? '✅ ${it.name}' : '${it.name} (removed)', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (it.sizeText != null) Text(it.sizeText!, style: const TextStyle(fontSize: 12, color: FwColors.teal)),
            ]),
          ),
          if (st.me?.showPrices != false && price != null && price > 0 && qty > 0)
            Text(money.format(price * qty), style: const TextStyle(fontWeight: FontWeight.w800, color: FwColors.green)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          if (it.hasBox && it.hasSplit)
            SegmentedButton<String>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(value: 'BOX', label: Text(it.packName('BOX'))),
                ButtonSegment(value: 'SPLIT', label: Text(it.packName('SPLIT'))),
              ],
              selected: {m.cartPack},
              onSelectionChanged: (sel) {
                final newPack = sel.first;
                final l = st.line(it.id, m.cartPack);
                if (l != null) {
                  st.switchPack(l, newPack);
                } else {
                  st.setQty(it.id, newPack, 1);
                }
                setState(() => m.cartPack = newPack);
              },
            )
          else
            Text(it.packName(m.cartPack), style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          QtyStepper(qty: qty, compact: true, color: FwColors.chatBar, onChanged: (q) => st.setQty(it.id, m.cartPack, q)),
        ]),
      ]),
    );
  }

  Widget _inputBar(AppState st) {
    if (_recording) {
      return Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
        child: Row(children: [
          const Icon(Icons.fiber_manual_record, color: Colors.red),
          const SizedBox(width: 8),
          Text('Recording  ${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          TextButton(onPressed: () => _stopRecording(send: false), child: const Text('Cancel')),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: FwColors.chatSend),
            onPressed: () => _stopRecording(send: true),
            icon: const Icon(Icons.send, color: Colors.white),
          ),
        ]),
      );
    }
    final hasText = _input.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Type a product or your order',
                fillColor: Colors.transparent,
                prefixIcon: Icon(Icons.search, color: FwColors.muted),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        FloatingActionButton(
          heroTag: 'chatSend',
          elevation: 1,
          backgroundColor: FwColors.chatSend,
          // Text typed: send it. Empty: tap the mic to record a voice note, then tap send to finish.
          onPressed: hasText ? _sendText : (st.me?.allowAi == false ? null : _startRecording),
          child: Icon(hasText ? Icons.send : Icons.mic, color: Colors.white),
        ),
      ]),
    );
  }

  Widget _linesCard(_Msg m, AppState st) {
    final lines = m.lines!;
    return _Bubble(
      mine: false,
      wide: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(m.done ? 'Added to your basket:' : 'I found these. Check and add:', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        for (final l in lines) _parsedRow(l, m.done, st),
        if (!m.done)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              if (m.sourceText != null && st.me?.allowAi != false)
                TextButton.icon(
                  onPressed: _thinking ? null : () => _smartRead(m.sourceText!),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Smart read'),
                ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: FwColors.chatSend),
                onPressed: () => _addLines(m),
                icon: const Icon(Icons.add_shopping_cart),
                label: Text('Add ${lines.where((l) => l.selected && l.itemId != null).length}'),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _parsedRow(ParsedLine l, bool done, AppState st) {
    final it = l.itemId == null ? null : st.byId[l.itemId];
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: it == null ? const Color(0xFFFFF3B0) : const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (!done)
            SizedBox(
              width: 30,
              child: Checkbox(
                value: l.selected && it != null,
                onChanged: it == null ? null : (v) => setState(() => l.selected = v ?? false),
              ),
            ),
          if (it != null) ItemIcon(name: it.name, category: it.category, size: 30),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: done
                  ? null
                  : () async {
                      final picked = await _pickProduct(it?.name ?? l.text);
                      if (picked != null) {
                        setState(() {
                          l.itemId = picked.id;
                          l.selected = true;
                          if (l.pack == 'SPLIT' && !picked.hasSplit) l.pack = 'BOX';
                          if (l.pack == 'BOX' && !picked.hasBox) l.pack = 'SPLIT';
                        });
                      }
                    },
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(it?.name ?? 'Not found - tap to choose', style: TextStyle(fontWeight: FontWeight.w700, color: it == null ? FwColors.orange : FwColors.ink)),
                Text('"${l.text}"${done ? '' : '  ·  tap to change'}', style: const TextStyle(fontSize: 11.5, color: FwColors.muted)),
              ]),
            ),
          ),
        ]),
        if (it != null)
          Row(children: [
            const SizedBox(width: 30),
            if (it.hasBox && it.hasSplit && !done)
              DropdownButton<String>(
                value: l.pack,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(value: 'BOX', child: Text(it.packName('BOX'))),
                  DropdownMenuItem(value: 'SPLIT', child: Text(it.packName('SPLIT'))),
                ],
                onChanged: (v) => setState(() => l.pack = v ?? l.pack),
              )
            else
              Text(it.packName(l.pack), style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            if (done)
              Text('× ${qtyText(l.qty)}', style: const TextStyle(fontWeight: FontWeight.w800))
            else
              QtyStepper(qty: l.qty, compact: true, color: FwColors.chatBar, onChanged: (q) => setState(() => l.qty = q <= 0 ? 1 : q)),
          ]),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  final bool mine;
  final bool wide;
  final Widget child;
  const _Bubble({required this.mine, required this.child, this.wide = false});

  @override
  Widget build(BuildContext context) => Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * (wide ? 0.94 : 0.8)),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: mine ? FwColors.chatMine : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(mine ? 14 : 2),
              bottomRight: Radius.circular(mine ? 2 : 14),
            ),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 2, offset: const Offset(0, 1))],
          ),
          child: child,
        ),
      );
}

/// Search sheet to choose (or change) the product of a read line.
class _ProductPicker extends StatefulWidget {
  final String initial;
  const _ProductPicker({required this.initial});
  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  late final TextEditingController _q = TextEditingController(text: widget.initial);

  @override
  Widget build(BuildContext context) {
    final st = context.read<AppState>();
    final results = st.matcher.search(_q.text, limit: 40);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _q,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'Search products', prefixIcon: Icon(Icons.search), fillColor: FwColors.soft),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: results.length,
              itemBuilder: (_, i) {
                final it = results[i];
                return ListTile(
                  leading: ItemIcon(name: it.name, category: it.category, size: 36),
                  title: Text(it.name),
                  subtitle: Text([it.code, if (it.sizeText != null) it.sizeText!].join(' · ')),
                  onTap: () => Navigator.pop(context, it),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
