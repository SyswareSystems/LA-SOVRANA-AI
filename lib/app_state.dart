import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'config.dart';
import 'models.dart';
import 'services/api.dart';
import 'services/matcher.dart';
import 'services/push.dart';
import 'services/storage.dart';

/// What happened when the customer pressed "Send order".
enum SendResult { sent, queued }

/// The whole app's data: sign-in, product list, favourites, basket, orders and orders waiting for signal.
/// Everything is saved on the phone, so the app opens instantly and works without signal.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final Api api = Api();
  final _uuid = const Uuid();
  Timer? _timer;
  bool _flushing = false;

  // ---------- Sign-in ----------
  String companyCode = '';
  String companyName = '';
  MeInfo? me;
  bool get signedIn => api.token != null && api.baseUrl.isNotEmpty;

  // ---------- Products ----------
  List<Item> items = [];
  List<Category> categories = [];
  Map<int, Item> byId = {};
  String? _etag;
  DateTime? catalogTime;
  Set<int> favourites = {};
  List<MyItem> myItems = [];
  late LocalMatcher matcher = LocalMatcher(const [], const {});

  // ---------- Basket and orders ----------
  List<CartLine> cart = [];
  String cartComment = '';
  DateTime? cartDelivery;
  String cartSource = 'BROWSE';
  List<AppOrder> orders = [];
  List<PendingOrder> pending = [];

  bool syncing = false;
  bool online = true;
  String? lastError;

  /// Shows messages (push received, errors) from anywhere.
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  final navigatorKey = GlobalKey<NavigatorState>();

  // =====================================================================
  // Start-up
  // =====================================================================

  Future<void> load() async {
    WidgetsBinding.instance.addObserver(this);
    api.baseUrl = await Storage.secret('baseUrl') ?? '';
    api.token = await Storage.secret('token');
    companyCode = await Storage.secret('companyCode') ?? '';
    companyName = await Storage.secret('companyName') ?? '';

    final meJson = await Storage.readJson('me');
    if (meJson is Map) me = MeInfo(Map<String, dynamic>.from(meJson));
    _applyMe();

    final cat = await Storage.readText('catalog');
    if (cat != null) _applyCatalog(cat);
    _etag = await Storage.secret('catalogEtag');

    final c = await Storage.readJson('cart');
    if (c is Map) {
      cart = ((c['lines'] as List?) ?? []).map((e) => CartLine.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      cartComment = (c['comment'] ?? '').toString();
      cartSource = (c['source'] ?? 'BROWSE').toString();
    }
    final p = await Storage.readJson('pending');
    if (p is List) pending = p.map((e) => PendingOrder.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    final o = await Storage.readJson('orders');
    if (o is List) orders = o.map((e) => AppOrder.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    notifyListeners();

    await Push.init(
      onForeground: (title, body) {
        toast('$title\n$body');
        refreshOrders();
      },
      onOpened: () => refreshOrders(),
    );
    Push.onTokenRefresh((t) => _registerDevice(t));

    if (signedIn) unawaited(syncAll());
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => flushPending());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && signedIn) unawaited(syncAll(quiet: true));
  }

  void toast(String text, {bool error = false}) {
    messengerKey.currentState?.showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? Colors.red.shade700 : null,
      duration: Duration(seconds: error ? 5 : 3),
    ));
  }

  // =====================================================================
  // Sign in / out
  // =====================================================================

  Future<String> findCompany(String code) async {
    final r = await Api.lookupCompany(code);
    if (r.url.isEmpty) throw ApiException('This company is not set up for app ordering yet.', 404);
    companyCode = code.trim().toUpperCase();
    companyName = r.name;
    api.baseUrl = r.url;
    await Storage.setSecret('companyCode', companyCode);
    await Storage.setSecret('companyName', companyName);
    await Storage.setSecret('baseUrl', api.baseUrl);
    notifyListeners();
    return r.name;
  }

  Future<void> login(String userName, String password) async {
    final r = await api.post('login', {'userName': userName.trim(), 'password': password, 'device': await _deviceInfo()});
    await _afterLogin(r);
  }

  /// QR code from Settings > Mobile App: FLOWARE1|https://server/path/|key
  Future<void> loginQr(String payload) async {
    // Trim each part: some scanners add spaces or a line break around the address.
    final parts = payload.trim().split('|').map((s) => s.replaceAll(RegExp(r'\s+'), '')).toList();
    if (parts.length != 3 || parts[0] != 'FLOWARE1' || !parts[1].startsWith('http')) {
      throw ApiException('This is not a valid login QR code.', 400);
    }
    api.baseUrl = parts[1];
    await Storage.setSecret('baseUrl', api.baseUrl);
    final r = await api.post('login-qr', {'key': parts[2], 'device': await _deviceInfo()});
    await _afterLogin(r);
  }

  Future<void> _afterLogin(dynamic r) async {
    api.token = r['token'].toString();
    await Storage.setSecret('token', api.token);
    me = MeInfo(Map<String, dynamic>.from(r['me'] as Map));
    companyCode = me!.companyCode.isNotEmpty ? me!.companyCode : companyCode;
    companyName = me!.companyName.isNotEmpty ? me!.companyName : companyName;
    await Storage.setSecret('companyCode', companyCode);
    await Storage.setSecret('companyName', companyName);
    await Storage.writeText('me', me!.encode());
    _applyMe();
    notifyListeners();
    await syncAll();
  }

  Future<Map<String, dynamic>> _deviceInfo() async =>
      {'pushToken': await Push.token(), 'platform': Push.platform, 'appVersion': AppConfig.appVersion};

  Future<void> _registerDevice(String token) async {
    if (!signedIn) return;
    try {
      await api.post('device', {'pushToken': token, 'platform': Push.platform, 'appVersion': AppConfig.appVersion});
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      final t = await Push.token();
      if (t != null) await api.post('logout', {'pushToken': t});
    } catch (_) {}
    final keepCode = companyCode, keepName = companyName, keepUrl = api.baseUrl;
    await Storage.clearAll();
    api.token = null;
    me = null;
    items = [];
    categories = [];
    byId = {};
    favourites = {};
    myItems = [];
    cart = [];
    orders = [];
    pending = [];
    _etag = null;
    // Keep the company so the next person only types their name and password.
    companyCode = keepCode;
    companyName = keepName;
    api.baseUrl = keepUrl;
    await Storage.setSecret('companyCode', keepCode);
    await Storage.setSecret('companyName', keepName);
    await Storage.setSecret('baseUrl', keepUrl);
    notifyListeners();
  }

  // =====================================================================
  // Sync
  // =====================================================================

  /// Signed-in details, product list (only when changed), orders, then anything waiting to be sent.
  Future<void> syncAll({bool quiet = false, bool refreshPrices = false}) async {
    if (!signedIn || syncing) return;
    syncing = true;
    notifyListeners();
    try {
      await refreshMe();
      await refreshCatalog(refreshPrices: refreshPrices);
      await flushPending();
      await refreshOrders();
      online = true;
      lastError = null;
    } on OfflineException {
      online = false;
    } on ApiException catch (e) {
      if (e.signedOut) {
        await logout();
        toast('Please sign in again.', error: true);
      } else {
        lastError = e.message;
        if (!quiet) toast(e.message, error: true);
      }
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> refreshMe() async {
    final r = await api.get('me');
    me = MeInfo(Map<String, dynamic>.from(r as Map));
    final newToken = me!.raw['newToken'];
    if (newToken != null && newToken.toString().isNotEmpty) {
      api.token = newToken.toString();
      await Storage.setSecret('token', api.token);
    }
    await Storage.writeText('me', me!.encode());
    _applyMe();
  }

  void _applyMe() {
    if (me == null) return;
    favourites = me!.favourites.toSet();
    myItems = me!.myItems;
    final dates = me!.deliveryDates;
    if (cartDelivery == null || !dates.any((d) => _sameDay(d, cartDelivery!))) {
      cartDelivery = dates.isNotEmpty ? dates.first : me!.earliestDelivery;
    }
    _rebuildMatcher();
  }

  Future<void> refreshCatalog({bool refreshPrices = false}) async {
    final r = await api.catalog(items.isEmpty ? null : _etag, refreshPrices: refreshPrices);
    if (r == null) return; // unchanged
    await Storage.writeText('catalog', r.body);
    _etag = r.etag;
    await Storage.setSecret('catalogEtag', _etag);
    _applyCatalog(r.body);
  }

  void _applyCatalog(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      items = ((j['items'] as List?) ?? []).map((e) => Item.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      categories = ((j['categories'] as List?) ?? []).map((e) => Category.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      byId = {for (final i in items) i.id: i};
      catalogTime = DateTime.tryParse((j['generated'] ?? '').toString());
      // Basket lines whose product disappeared are removed.
      cart.removeWhere((l) => !byId.containsKey(l.itemId));
      _rebuildMatcher();
    } catch (_) {}
  }

  void _rebuildMatcher() {
    matcher = LocalMatcher(items, {...favourites, ...myItems.map((m) => m.itemId)});
  }

  Future<void> refreshOrders() async {
    if (!signedIn) return;
    try {
      final r = await api.get('orders', query: {'days': '${AppConfig.reorderDays}'});
      orders = ((r['orders'] as List?) ?? []).map((e) => AppOrder.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      await Storage.writeJson('orders', (r['orders'] as List?) ?? []);
      notifyListeners();
    } on OfflineException {
      online = false;
    } catch (_) {}
  }

  // =====================================================================
  // Favourites
  // =====================================================================

  Future<void> toggleFavourite(int itemId) async {
    final on = !favourites.contains(itemId);
    on ? favourites.add(itemId) : favourites.remove(itemId);
    notifyListeners();
    try {
      final r = await api.post('favourites', {'itemId': itemId, 'on': on});
      favourites = ((r['favourites'] as List?) ?? []).map((e) => (e as num).toInt()).toSet();
      me?.raw['favourites'] = favourites.toList();
      if (me != null) await Storage.writeText('me', me!.encode());
      _rebuildMatcher();
    } catch (e) {
      on ? favourites.remove(itemId) : favourites.add(itemId);
      toast(e is OfflineException ? 'No signal: favourite not saved.' : e.toString(), error: true);
    }
    notifyListeners();
  }

  // =====================================================================
  // Basket
  // =====================================================================

  double qtyInCart(int itemId, String pack) {
    for (final l in cart) {
      if (l.itemId == itemId && l.pack == pack) return l.qty;
    }
    return 0;
  }

  CartLine? line(int itemId, String pack) {
    for (final l in cart) {
      if (l.itemId == itemId && l.pack == pack) return l;
    }
    return null;
  }

  void setQty(int itemId, String pack, double qty, {String? comment}) {
    qty = qty < 0 ? 0 : (qty * 1000).roundToDouble() / 1000;
    final l = line(itemId, pack);
    if (l == null) {
      if (qty > 0) cart.add(CartLine(itemId: itemId, pack: pack, qty: qty, comment: comment ?? ''));
    } else if (qty <= 0) {
      cart.remove(l);
    } else {
      l.qty = qty;
      if (comment != null) l.comment = comment;
    }
    _saveCart();
  }

  void addQty(int itemId, String pack, double add) => setQty(itemId, pack, qtyInCart(itemId, pack) + add);

  void setComment(CartLine l, String comment) {
    l.comment = comment.trim();
    _saveCart();
  }

  /// Box <-> split for a basket line (joins an existing line of the other pack).
  void switchPack(CartLine l, String pack) {
    if (l.pack == pack) return;
    final other = line(l.itemId, pack);
    if (other != null) {
      other.qty += l.qty;
      cart.remove(l);
    } else {
      l.pack = pack;
    }
    _saveCart();
  }

  void removeLine(CartLine l) {
    cart.remove(l);
    _saveCart();
  }

  void clearCart() {
    cart = [];
    cartComment = '';
    cartSource = 'BROWSE';
    _saveCart();
  }

  /// Puts a past order (or a waiting one) into the basket to change and send again.
  void loadIntoCart(List<CartLine> lines, {bool replace = true, String source = 'REORDER', String comment = ''}) {
    if (replace) cart = [];
    var missing = 0;
    for (final l in lines) {
      if (!byId.containsKey(l.itemId)) {
        missing++;
        continue;
      }
      final existing = line(l.itemId, l.pack);
      if (existing != null) {
        existing.qty += l.qty;
      } else {
        cart.add(CartLine(itemId: l.itemId, pack: l.pack, qty: l.qty, comment: l.comment));
      }
    }
    cartSource = source;
    if (comment.isNotEmpty) cartComment = comment;
    _saveCart();
    if (missing > 0) toast('$missing product(s) are no longer available and were left out.');
  }

  int get cartCount => cart.length;

  double get cartTotal {
    var t = 0.0;
    for (final l in cart) {
      t += l.qty * (byId[l.itemId]?.price(l.pack) ?? 0);
    }
    return t;
  }

  void setCartComment(String c) {
    cartComment = c;
    _saveCart();
  }

  void setDelivery(DateTime d) {
    cartDelivery = d;
    notifyListeners();
  }

  void setSource(String s) {
    cartSource = s;
    _saveCart();
  }

  void _saveCart() {
    notifyListeners();
    Storage.writeJson('cart', {'lines': cart.map((e) => e.toJson()).toList(), 'comment': cartComment, 'source': cartSource});
  }

  // =====================================================================
  // Sending orders (kept on the phone when there is no signal)
  // =====================================================================

  /// Sends the basket. No signal: the order is kept and sent automatically later (never twice).
  Future<SendResult> sendOrder() async {
    if (cart.isEmpty) throw ApiException('Your basket is empty.', 400);
    final clientId = _uuid.v4();
    final body = <String, dynamic>{
      'clientOrderId': clientId,
      'source': cartSource,
      'comment': cartComment.trim(),
      'deliveryDate': cartDelivery == null ? null : _ymd(cartDelivery!),
      'lines': cart
          .map((l) => {'itemId': l.itemId, 'pack': l.pack, 'qty': l.qty, 'price': byId[l.itemId]?.price(l.pack) ?? 0, 'comment': l.comment})
          .toList(),
    };
    try {
      final r = await api.post('orders', body);
      _addOrder(AppOrder.fromJson(Map<String, dynamic>.from(r['order'] as Map)));
      clearCart();
      online = true;
      return SendResult.sent;
    } on OfflineException {
      online = false;
      pending.add(PendingOrder(clientOrderId: clientId, body: body, created: DateTime.now()));
      await _savePending();
      clearCart();
      return SendResult.queued;
    }
  }

  /// Sends orders kept while there was no signal. A refused order (e.g. cut-off passed) stays with its reason.
  Future<void> flushPending() async {
    if (_flushing || pending.isEmpty || !signedIn) return;
    _flushing = true;
    try {
      for (final p in List<PendingOrder>.from(pending)) {
        if (p.error != null) continue;
        try {
          final r = await api.post('orders', p.body);
          pending.remove(p);
          _addOrder(AppOrder.fromJson(Map<String, dynamic>.from(r['order'] as Map)));
          toast('Your saved order was sent.');
        } on OfflineException {
          online = false;
          break;
        } on ApiException catch (e) {
          if (e.signedOut) break;
          p.error = e.message;
          toast('A saved order could not be sent: ${e.message}', error: true);
        }
      }
      await _savePending();
    } finally {
      _flushing = false;
      notifyListeners();
    }
  }

  /// A refused saved order: back into the basket to fix (e.g. pick a new delivery date).
  void editPending(PendingOrder p) {
    pending.remove(p);
    _savePending();
    loadIntoCart(p.lines, source: (p.body['source'] ?? 'BROWSE').toString(), comment: (p.body['comment'] ?? '').toString());
  }

  void deletePending(PendingOrder p) {
    pending.remove(p);
    _savePending();
    notifyListeners();
  }

  Future<void> _savePending() => Storage.writeJson('pending', pending.map((e) => e.toJson()).toList());

  void _addOrder(AppOrder o) {
    orders.removeWhere((x) => x.id == o.id || x.clientOrderId == o.clientOrderId);
    orders.insert(0, o);
    notifyListeners();
  }

  // =====================================================================
  // Smart read (AI on the server): typed text or a voice note
  // =====================================================================

  Future<({String? transcript, List<ParsedLine> lines})> smartRead({String? text, List<int>? audio, String mime = 'audio/mp4'}) async {
    final r = await api.post('parse', {
      if (text != null) 'text': text,
      if (audio != null) 'audio': base64Encode(audio),
      if (audio != null) 'mime': mime,
    });
    final lines = ((r['lines'] as List?) ?? []).map((e) => ParsedLine.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    return (transcript: r['transcript']?.toString(), lines: lines);
  }

  // =====================================================================
  // Helpers
  // =====================================================================

  List<Item> get favouriteItems => favourites.map((id) => byId[id]).whereType<Item>().toList()..sort((a, b) => a.name.compareTo(b.name));

  List<Item> get pastItems => myItems.map((m) => byId[m.itemId]).whereType<Item>().toList();

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
