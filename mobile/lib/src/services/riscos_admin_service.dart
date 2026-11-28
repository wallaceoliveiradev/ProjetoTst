import 'dart:convert';

import '../models/risco_admin.dart';
import '../models/risco_usuario.dart';
import 'api_client.dart';

class RiscosAdminService {
  final ApiClient _api = ApiClient.instance;

  Future<List<RiscoAdmin>> buscarAltosAtivos() async {
    final response = await _api.get(
      'riscos',
      queryParameters: const {'nivel': 'ALTO', 'situacao': 'ATIVO'},
    );
    _api.requireStatus(response, const [
      200,
    ], fallback: 'Não foi possível carregar os riscos altos ativos.');

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List<dynamic>) {
      throw const FormatException(
        'A API retornou uma lista de riscos inválida.',
      );
    }

    final riscos = decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('A API retornou um risco inválido.');
      }
      return RiscoAdmin.fromJson(item);
    }).toList();

    return riscos
        .where(
          (risco) =>
              risco.nivel == NivelRisco.alto &&
              risco.situacao.trim().toUpperCase() == 'ATIVO',
        )
        .toList();
  }
}
