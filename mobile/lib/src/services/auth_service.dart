import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/usuario.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _api = ApiClient.instance;

  Future<Usuario> login(String email, String senha) async {
    late final http.Response response;
    try {
      response = await _api.post(
        'auth/login',
        authenticated: false,
        body: {'email': email.trim(), 'senha': senha},
      );
    } on TimeoutException {
      throw Exception(
        'A API não respondeu em 20 segundos. Confira se ela está em execução '
        'e se o endereço configurado pode ser acessado por este dispositivo.',
      );
    } on http.ClientException catch (error) {
      final orientacao = kIsWeb
          ? ' Se estiver usando o navegador, habilite CORS na API para a origem do Flutter Web.'
          : ' Confira o endereço da API e se este dispositivo está na mesma rede.';
      throw Exception(
        'Não foi possível conectar à API em ${_api.uri('auth/login')}.'
        '$orientacao Detalhe: ${error.message}',
      );
    }

    if (response.statusCode == 401) {
      throw Exception('E-mail ou senha inválidos.');
    }
    if (response.statusCode == 423) {
      throw Exception(
        'Conta bloqueada após tentativas inválidas. Procure o administrador.',
      );
    }
    if (response.statusCode == 403) {
      throw Exception('Conta inativa. Procure o administrador.');
    }
    _api.requireStatus(response, const [
      200,
    ], fallback: 'Não foi possível entrar.');

    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final token = body['token'] as String?;
      final usuarioJson = body['usuario'] as Map<String, dynamic>?;
      if (token == null || token.isEmpty || usuarioJson == null) {
        throw const FormatException('A resposta de login veio incompleta.');
      }
      final usuario = Usuario.fromJson(usuarioJson);
      _api.setToken(token);
      return usuario;
    } on FormatException catch (error) {
      _api.clearToken();
      throw Exception('Resposta de login inválida: ${error.message}');
    }
  }

  void logout() => _api.clearToken();
}
