import 'dart:convert';

import '../models/mensagem_suporte.dart';
import 'api_client.dart';

class SuporteService {
  final ApiClient _api = ApiClient.instance;

  Future<MensagemSuporte> enviar(TipoSuporte tipo, String mensagem) async {
    final response = await _api.post(
      'suporte',
      body: {'tipo': tipo.apiValue, 'mensagem': mensagem.trim()},
    );
    _api.requireStatus(response, [201]);
    return _decodificar(utf8.decode(response.bodyBytes));
  }

  Future<List<MensagemSuporte>> listarParaAdmin() async {
    final response = await _api.get('suporte/admin');
    _api.requireStatus(response, [200]);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List<dynamic>) {
      throw const FormatException(
        'A API retornou mensagens de suporte inválidas.',
      );
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(MensagemSuporte.fromJson)
        .toList();
  }

  Future<MensagemSuporte> marcarComoVisualizada(int id) async {
    final response = await _api.patch(
      'suporte/admin/$id/visualizada',
      body: {},
    );
    _api.requireStatus(response, [200]);
    return _decodificar(utf8.decode(response.bodyBytes));
  }

  Future<void> excluir(int id) async {
    final response = await _api.delete('suporte/admin/$id');
    _api.requireStatus(response, [204]);
  }

  MensagemSuporte _decodificar(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('A API retornou uma mensagem inválida.');
    }
    return MensagemSuporte.fromJson(decoded);
  }
}
