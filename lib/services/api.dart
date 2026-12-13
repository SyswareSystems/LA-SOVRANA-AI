import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';

/// A problem the customer should read (wrong password, cut-off passed...).
class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  bool get signedOut => status == 401;
  @override
  String toString() => message;
}

/// No signal or the server could not be reached: the order is kept and sent later.
class OfflineException implements Exception {
  @override
  String toString() => 'No connection. Please check your signal.';
}

/// Talks to https://SERVER/mobile/v1/...
class Api {
  String baseUrl; // e.g. https://flowareai.co.uk/FLOWARENEW/
  String? token;
  final http.Client _http = http.Client();

  Api({this.baseUrl = '', this.token});

  Uri _u(String path, [Map<String, String>? query]) {
    final b = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return Uri.parse('${b}mobile/v1/$path').replace(queryParameters: query);
  }

  Map<String, String> _headers({Map<String, String>? extra}) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
        if (token != null) 'Authorization': 'Bearer $token',
        'X-App-Version': AppConfig.appVersion,
        ...?extra,
      };

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(AppConfig.timeout);
    } on SocketException {
      throw OfflineException();
    } on TimeoutException {
      throw OfflineException();
    } on http.ClientException {
      throw OfflineException();
    } on HandshakeException {
      throw OfflineException();
    }
  }

  dynamic _decode(http.Response r) {
    dynamic body;
    try {
      body = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      body = null;
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return body;
    final msg = (body is Map && body['error'] != null) ? body['error'].toString() : 'The server answered ${r.statusCode}. Please try again.';
    throw ApiException(msg, r.statusCode);
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async =>
      _decode(await _send(() => _http.get(_u(path, query), headers: _headers())));

  Future<dynamic> post(String path, Map<String, dynamic> body) async =>
      _decode(await _send(() => _http.post(_u(path), headers: _headers(), body: jsonEncode(body))));

  /// Product list with ETag: returns null when the phone already has the latest list (304).
  Future<({String body, String? etag})?> catalog(String? etag, {bool refreshPrices = false}) async {
    final r = await _send(() => _http.get(
          _u('catalog', refreshPrices ? {'prices': 'refresh'} : null),
          headers: _headers(extra: {if (etag != null) 'If-None-Match': etag}),
        ));
    if (r.statusCode == 304) return null;
    if (r.statusCode != 200) {
      _decode(r); // throws with the server's message
    }
    return (body: utf8.decode(r.bodyBytes), etag: r.headers['etag']);
  }

  /// Company code > server address (from the Floware directory).
  static Future<({String name, String url})> lookupCompany(String code) async {
    try {
      final uri = Uri.parse(AppConfig.directoryUrl).replace(queryParameters: {'code': code.trim().toUpperCase()});
      final r = await http.get(uri, headers: {'Accept': 'application/json'}).timeout(AppConfig.timeout);
      final body = r.body.isEmpty ? null : jsonDecode(r.body);
      if (r.statusCode != 200) {
        throw ApiException((body is Map ? body['error'] : null)?.toString() ?? 'Company code not found.', r.statusCode);
      }
      return (name: (body['name'] ?? '').toString(), url: (body['url'] ?? '').toString());
    } on SocketException {
      throw OfflineException();
    } on TimeoutException {
      throw OfflineException();
    } on http.ClientException {
      throw OfflineException();
    }
  }
}
