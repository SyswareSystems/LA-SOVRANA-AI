import 'dart:convert';

double _d(dynamic v) => v == null ? 0 : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
double? _dn(dynamic v) => v == null ? null : (v is num ? v.toDouble() : double.tryParse(v.toString()));
int _i(dynamic v) => v == null ? 0 : (v is num ? v.toInt() : int.tryParse(v.toString()) ?? 0);

/// One product from the server's list (with this customer's prices).
class Item {
  final int id;
  final String code;
  final String name;
  final String category;
  final int? boxUomId;
  final String? boxUom;
  final int? splitUomId;
  final String? splitUom;
  final double? size; // how many split units in one box (e.g. 5 = 5 kg)
  final double? boxPrice;
  final double? splitPrice;
  late final String searchText = '${name.toLowerCase()} ${code.toLowerCase()} ${category.toLowerCase()}';

  Item({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    this.boxUomId,
    this.boxUom,
    this.splitUomId,
    this.splitUom,
    this.size,
    this.boxPrice,
    this.splitPrice,
  });

  bool get hasBox => (boxUomId ?? 0) > 0;
  bool get hasSplit => (splitUomId ?? 0) > 0;

  String get defaultPack => hasBox ? 'BOX' : 'SPLIT';

  String packName(String pack) {
    final n = pack == 'SPLIT' ? (splitUom ?? 'Split') : (boxUom ?? 'Box');
    return _nice(n);
  }

  double? price(String pack) => pack == 'SPLIT' ? splitPrice : boxPrice;

  /// "1 Box = 5 Kg" when the size is known.
  String? get sizeText {
    if (!hasBox || !hasSplit || size == null || size! <= 0) return null;
    final s = size! == size!.roundToDouble() ? size!.toInt().toString() : size!.toString();
    return '1 ${packName('BOX')} = $s ${packName('SPLIT')}';
  }

  static String _nice(String s) {
    s = s.trim();
    if (s.isEmpty) return s;
    if (s.length <= 3) return s.toUpperCase();
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: _i(j['id']),
        code: (j['code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        category: (j['cat'] ?? 'All products').toString(),
        boxUomId: j['boxUomId'] == null ? null : _i(j['boxUomId']),
        boxUom: j['boxUom']?.toString(),
        splitUomId: j['splitUomId'] == null ? null : _i(j['splitUomId']),
        splitUom: j['splitUom']?.toString(),
        size: _dn(j['size']),
        boxPrice: _dn(j['boxPrice']),
        splitPrice: _dn(j['splitPrice']),
      );
}

class Category {
  final String name;
  final int count;
  Category(this.name, this.count);
  factory Category.fromJson(Map<String, dynamic> j) => Category((j['name'] ?? '').toString(), _i(j['count']));
}

/// A product in the basket.
class CartLine {
  final int itemId;
  String pack; // BOX | SPLIT
  double qty;
  String comment;

  CartLine({required this.itemId, required this.pack, required this.qty, this.comment = ''});

  String get key => '$itemId|$pack';

  Map<String, dynamic> toJson() => {'itemId': itemId, 'pack': pack, 'qty': qty, 'comment': comment};

  factory CartLine.fromJson(Map<String, dynamic> j) => CartLine(
        itemId: _i(j['itemId']),
        pack: (j['pack'] ?? 'BOX').toString(),
        qty: _d(j['qty']),
        comment: (j['comment'] ?? '').toString(),
      );
}

class OrderLine {
  final int itemId;
  final String code;
  final String name;
  final String pack;
  final double qty;
  final double price;
  final String comment;

  OrderLine({required this.itemId, required this.code, required this.name, required this.pack, required this.qty, required this.price, required this.comment});

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        itemId: _i(j['itemId']),
        code: (j['code'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        pack: (j['pack'] ?? 'BOX').toString(),
        qty: _d(j['qty']),
        price: _d(j['price']),
        comment: (j['comment'] ?? '').toString(),
      );
}

/// An order placed from the app (from the server, or waiting to be sent).
class AppOrder {
  final int id; // 0 while waiting to be sent
  final String clientOrderId;
  final String orderNo;
  final String source;
  final String comment;
  final DateTime? deliveryDate;
  final String status; // RECEIVED | ACCEPTED | EXPORTED | CANCELLED | FAILED | WAITING
  final String statusNote;
  final String syswareRef;
  final double total;
  final DateTime? created;
  final String placedBy;
  final List<OrderLine> lines;

  AppOrder({
    required this.id,
    required this.clientOrderId,
    required this.orderNo,
    required this.source,
    required this.comment,
    required this.deliveryDate,
    required this.status,
    required this.statusNote,
    required this.syswareRef,
    required this.total,
    required this.created,
    required this.placedBy,
    required this.lines,
  });

  factory AppOrder.fromJson(Map<String, dynamic> j) => AppOrder(
        id: _i(j['id']),
        clientOrderId: (j['clientOrderId'] ?? '').toString(),
        orderNo: (j['orderNo'] ?? '').toString(),
        source: (j['source'] ?? '').toString(),
        comment: (j['comment'] ?? '').toString(),
        deliveryDate: DateTime.tryParse((j['deliveryDate'] ?? '').toString()),
        status: (j['status'] ?? '').toString(),
        statusNote: (j['statusNote'] ?? '').toString(),
        syswareRef: (j['syswareRef'] ?? '').toString(),
        total: _d(j['total']),
        created: DateTime.tryParse((j['created'] ?? '').toString()),
        placedBy: (j['placedBy'] ?? '').toString(),
        lines: ((j['lines'] as List?) ?? []).map((e) => OrderLine.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

/// An order kept on the phone until there is signal.
class PendingOrder {
  final String clientOrderId;
  final Map<String, dynamic> body;
  final DateTime created;
  String? error; // set when the server refused it (e.g. cut-off passed)

  PendingOrder({required this.clientOrderId, required this.body, required this.created, this.error});

  Map<String, dynamic> toJson() => {'clientOrderId': clientOrderId, 'body': body, 'created': created.toIso8601String(), 'error': error};

  factory PendingOrder.fromJson(Map<String, dynamic> j) => PendingOrder(
        clientOrderId: j['clientOrderId'].toString(),
        body: Map<String, dynamic>.from(j['body'] as Map),
        created: DateTime.tryParse(j['created'].toString()) ?? DateTime.now(),
        error: j['error']?.toString(),
      );

  List<CartLine> get lines =>
      ((body['lines'] as List?) ?? []).map((e) => CartLine.fromJson(Map<String, dynamic>.from(e as Map))).toList();
}

/// A product the customer bought before (any channel).
class MyItem {
  final int itemId;
  final int times;
  final double? lastQty;
  MyItem(this.itemId, this.times, this.lastQty);
  factory MyItem.fromJson(Map<String, dynamic> j) => MyItem(_i(j['itemId']), _i(j['times']), _dn(j['lastQty']));
}

/// Signed-in details from GET /me.
class MeInfo {
  final Map<String, dynamic> raw;
  MeInfo(this.raw);

  String get userName => (raw['user']?['userName'] ?? '').toString();
  String get displayName => (raw['user']?['displayName'] ?? userName).toString();
  String get customerName => (raw['customer']?['name'] ?? '').toString();
  String get companyName => (raw['company']?['name'] ?? '').toString();
  String get companyCode => (raw['company']?['code'] ?? '').toString();
  String get phone => (raw['company']?['phone'] ?? '').toString();
  String get email => (raw['company']?['email'] ?? '').toString();
  String get welcome => (raw['company']?['welcome'] ?? '').toString();
  String get cutoff => (raw['rules']?['cutoff'] ?? '22:00').toString();
  bool get showPrices => raw['rules']?['showPrices'] != false;
  bool get allowAi => raw['rules']?['allowAi'] != false;
  DateTime? get earliestDelivery => DateTime.tryParse((raw['rules']?['earliestDelivery'] ?? '').toString());
  List<DateTime> get deliveryDates => ((raw['rules']?['deliveryDates'] as List?) ?? [])
      .map((e) => DateTime.tryParse(e.toString()))
      .whereType<DateTime>()
      .toList();
  List<int> get favourites => ((raw['favourites'] as List?) ?? []).map((e) => _i(e)).toList();
  List<MyItem> get myItems =>
      ((raw['myItems'] as List?) ?? []).map((e) => MyItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();

  String encode() => jsonEncode(raw);
}

/// A line the AI (or the phone's own matcher) read from typed text or a voice note.
class ParsedLine {
  final String text;
  double qty;
  String pack;
  int? itemId;
  final String comment;
  final List<int> alternatives;
  bool selected = true;

  ParsedLine({required this.text, required this.qty, required this.pack, this.itemId, this.comment = '', this.alternatives = const []});

  factory ParsedLine.fromJson(Map<String, dynamic> j) => ParsedLine(
        text: (j['text'] ?? '').toString(),
        qty: _d(j['qty']) <= 0 ? 1 : _d(j['qty']),
        pack: (j['pack'] ?? 'BOX').toString(),
        itemId: j['itemId'] == null ? null : _i(j['itemId']),
        comment: (j['comment'] ?? '').toString(),
        alternatives: ((j['alternatives'] as List?) ?? []).map((e) => _i(e)).toList(),
      );
}
