import 'dart:convert';

import '../models/solicitacao_epi.dart';
import 'api_client.dart';

class SolicitacaoEpiService {
  final ApiClient _api = ApiClient.instance;

  Future<void> enviar({
    required bool devolucao,
    required String epi,
    required int quantidade,
    required String motivo,
  }) async {
    final response = await _api.post(
      'solicitacoes-epis',
      body: {
        'tipo': devolucao ? 'DEVOLUCAO' : 'SOLICITACAO',
        'epi': epi,
        'quantidade': quantidade,
        'motivo': motivo.trim(),
      },
    );
    _api.requireStatus(response, const [
      201,
    ], fallback: 'NÃ£o foi possÃ­vel enviar o pedido.');
  }

  Future<List<SolicitacaoEpi>> listarParaAdmin() async {
    final response = await _api.get('solicitacoes-epis/admin');
    _api.requireStatus(response, const [
      200,
    ], fallback: 'Erro ao carregar os pedidos de EPI.');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return json
        .map((item) => SolicitacaoEpi.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> marcarComoVisualizada(int id) async {
    final response = await _api.patch(
      'solicitacoes-epis/admin/$id/visualizada',
      body: {},
    );
    _api.requireStatus(response, const [
      200,
    ], fallback: 'NÃ£o foi possÃ­vel atualizar o alerta.');
  }

  Future<void> excluir(int id) async {
    final response = await _api.delete('solicitacoes-epis/admin/$id');
    _api.requireStatus(response, const [
      204,
    ], fallback: 'NÃ£o foi possÃ­vel excluir o alerta.');
  }
}
