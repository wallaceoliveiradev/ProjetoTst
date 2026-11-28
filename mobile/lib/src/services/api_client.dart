import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

/// Shared HTTP client for the TST API. Keeps the JWT in memory for the session
/// and attaches it to every protected request.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();
  static const Duration _timeout = Duration(seconds: 20);

  String? _token;
  void Function()? _unauthorizedHandler;
  bool _sessionExpired = false;

  void setUnauthorizedHandler(void Function() handler) =>
      _unauthorizedHandler = handler;

  void setToken(String token) {
    _token = token;
    _sessionExpired = false;
  }

  void clearToken() {
    _token = null;
    _sessionExpired = false;
  }

  void _expireSession() {
    if (_token == null || _sessionExpired) return;
    _token = null;
    _sessionExpired = true;
    _unauthorizedHandler?.call();
  }

  Uri uri(String path, {Map<String, String>? queryParameters}) {
    final base = ApiConfig.baseUrl.replaceFirst(RegExp(r'/$'), '');
    final cleanPath = path.replaceFirst(RegExp(r'^/'), '');
    return Uri.parse('$base/$cleanPath').replace(
      queryParameters: (queryParameters?.isEmpty ?? true)
          ? null
          : queryParameters,
    );
  }

  Map<String, String> headers({bool authenticated = true, bool json = true}) {
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json; charset=utf-8',
      if (authenticated && _token != null) 'Authorization': 'Bearer $_token',
    };
  }

  Future<http.Response> get(
    String path, {
    Map<String, String>? queryParameters,
  }) => http
      .get(uri(path, queryParameters: queryParameters), headers: headers())
      .timeout(_timeout);

  Future<http.Response> post(
    String path, {
    Object? body,
    bool authenticated = true,
  }) => http
      .post(
        uri(path),
        headers: headers(authenticated: authenticated),
        body: body == null ? null : jsonEncode(body),
      )
      .timeout(_timeout);

  Future<http.Response> put(String path, {Object? body}) => http
      .put(
        uri(path),
        headers: headers(),
        body: body == null ? null : jsonEncode(body),
      )
      .timeout(_timeout);

  Future<http.Response> patch(String path, {Object? body}) => http
      .patch(
        uri(path),
        headers: headers(),
        body: body == null ? null : jsonEncode(body),
      )
      .timeout(_timeout);

  Future<http.Response> delete(String path) =>
      http.delete(uri(path), headers: headers()).timeout(_timeout);

  String responseMessage(http.Response response, {String? fallback}) {
    final raw = utf8.decode(response.bodyBytes).trim();
    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final message =
              decoded['message'] ?? decoded['detail'] ?? decoded['error'];
          if (message is String && message.trim().isNotEmpty) return message;
        }
      } on FormatException {
        // Spring may return a plain-text error body.
      }
      if (!raw.startsWith('<')) return raw;
    }

    return switch (response.statusCode) {
      401 => 'Sua sessão expirou. Entre novamente.',
      403 => 'Sua conta não tem permissão para esta ação.',
      404 => 'O recurso solicitado não foi encontrado.',
      409 => 'Não foi possível concluir por conflito com os dados atuais.',
      423 => 'Conta bloqueada. Entre em contato com o administrador.',
      _ =>
        fallback ?? 'Falha na comunicação com a API (${response.statusCode}).',
    };
  }

  void requireStatus(
    http.Response response,
    Iterable<int> accepted, {
    String? fallback,
  }) {
    if (!accepted.contains(response.statusCode)) {
      if (response.statusCode == 401) _expireSession();
      throw Exception(responseMessage(response, fallback: fallback));
    }
  }
}
