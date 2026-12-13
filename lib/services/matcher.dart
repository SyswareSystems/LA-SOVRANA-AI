import '../models.dart';

/// Reads typed orders on the phone itself (no server, works offline), e.g.
///   "2 box tomatoes, 5kg red onion
///    lemons x3   and 1 case of iceberg"
/// Each part becomes a line: quantity, box or split, and the best matching products.
class LocalMatcher {
  static const _boxWords = {'box', 'boxes', 'bx', 'case', 'cases', 'cs', 'ctn', 'carton', 'cartons', 'crate', 'crates', 'tray', 'trays', 'sack', 'sacks', 'bag', 'bags', 'net', 'nets', 'cassa', 'casse'};
  static const _splitWords = {'kg', 'kgs', 'kilo', 'kilos', 'g', 'gr', 'each', 'ea', 'pc', 'pcs', 'piece', 'pieces', 'bunch', 'bunches', 'punnet', 'punnets', 'head', 'heads', 'pkt', 'packet', 'lb', 'lbs', 'ltr', 'litre', 'l', 'unit', 'units', 'loose', 'split'};
  static const _noise = {'of', 'x', 'please', 'pls', 'and', 'the', 'a', 'some', 'for', 'tomorrow', 'need', 'i', 'we', 'want', 'order', 'can', 'you', 'send', 'me', 'us', 'thanks', 'thank', 'hi', 'hello'};
  static final _numWords = {'one': 1.0, 'two': 2.0, 'three': 3.0, 'four': 4.0, 'five': 5.0, 'six': 6.0, 'seven': 7.0, 'eight': 8.0, 'nine': 9.0, 'ten': 10.0, 'half': 0.5, 'dozen': 12.0};

  final List<Item> items;
  final Set<int> boost; // favourites and products bought before rank higher
  LocalMatcher(this.items, this.boost);

  /// Splits the text into parts and matches each one.
  List<ParsedLine> read(String text) {
    final parts = text
        .replaceAll(RegExp(r'\s+(and|&|\+)\s+', caseSensitive: false), '\n')
        .split(RegExp(r'[\n,;]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final out = <ParsedLine>[];
    for (final p in parts) {
      final line = _readPart(p);
      if (line != null) out.add(line);
    }
    return out;
  }

  ParsedLine? _readPart(String part) {
    var qty = 0.0;
    String? pack;
    final words = <String>[];
    // "5kg" -> "5 kg", "x3" -> "3"
    final normal = part
        .toLowerCase()
        .replaceAllMapped(RegExp(r'(\d)([a-z]+)'), (m) => '${m[1]} ${m[2]}')
        .replaceAllMapped(RegExp(r'\bx\s*(\d)'), (m) => m[1]!);
    for (final raw in normal.split(RegExp(r'[^a-z0-9.]+'))) {
      final w = raw.trim();
      if (w.isEmpty) continue;
      final n = double.tryParse(w);
      if (n != null && qty == 0) {
        qty = n;
        continue;
      }
      if (_numWords.containsKey(w) && qty == 0) {
        qty = _numWords[w]!;
        continue;
      }
      if (_boxWords.contains(w)) {
        pack ??= 'BOX';
        continue;
      }
      if (_splitWords.contains(w)) {
        pack ??= 'SPLIT';
        continue;
      }
      if (_noise.contains(w)) continue;
      words.add(w);
    }
    if (words.isEmpty) return null;
    final found = search(words.join(' '), limit: 4);
    final best = found.isEmpty ? null : found.first;
    var p = pack ?? best?.defaultPack ?? 'BOX';
    if (best != null) {
      if (p == 'SPLIT' && !best.hasSplit) p = 'BOX';
      if (p == 'BOX' && !best.hasBox) p = 'SPLIT';
    }
    return ParsedLine(
      text: part,
      qty: qty <= 0 ? 1 : qty,
      pack: p,
      itemId: best?.id,
      alternatives: found.map((e) => e.id).toList(),
    );
  }

  /// Every typed word must appear in the product (in any order); words that start a product word score higher.
  List<Item> search(String query, {int limit = 30}) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return [];
    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final scored = <(Item, double)>[];
    for (final it in items) {
      final hay = it.searchText;
      var score = 0.0;
      var all = true;
      for (final t in tokens) {
        final variants = _variants(t);
        var hit = false;
        for (final v in variants) {
          final idx = hay.indexOf(v);
          if (idx < 0) continue;
          hit = true;
          final atWordStart = idx == 0 || hay[idx - 1] == ' ';
          score += atWordStart ? 3 : 1;
          if (it.code.toLowerCase() == v) score += 6;
          break;
        }
        if (!hit) {
          all = false;
          break;
        }
      }
      if (!all) continue;
      if (it.name.toLowerCase().startsWith(tokens.first)) score += 2;
      if (boost.contains(it.id)) score += 4;
      score -= it.name.length / 100; // shorter names first when equal
      scored.add((it, score));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.take(limit).map((e) => e.$1).toList();
  }

  /// "tomatoes" also finds "tomato", "potatoes" finds "potato", "cherries" finds "cherry".
  static List<String> _variants(String t) {
    final v = <String>[t];
    if (t.length > 4 && t.endsWith('ies')) v.add('${t.substring(0, t.length - 3)}y');
    if (t.length > 4 && t.endsWith('oes')) v.add(t.substring(0, t.length - 2));
    if (t.length > 3 && t.endsWith('s')) v.add(t.substring(0, t.length - 1));
    return v;
  }
}
