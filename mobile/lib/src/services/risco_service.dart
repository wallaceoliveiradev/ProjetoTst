import 'dart:convert';

import '../models/risco_usuario.dart';
import 'api_client.dart';

class RiscoService {
  Future<List<RiscoUsuario>> buscarMinhasAssociacoes() async {
    final response = await ApiClient.instance.get('usuarios/me/riscos');
    ApiClient.instance.requireStatus(response, [
      200,
    ], fallback: 'Não foi possível carregar os riscos associados.');

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List<dynamic>) {
      throw const FormatException(
        'A API retornou uma lista de riscos inválida.',
      );
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(RiscoUsuario.fromJson)
        .toList();
  }
}
