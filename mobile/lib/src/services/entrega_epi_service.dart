import 'dart:convert';

import '../models/entrega_epi.dart';
import 'api_client.dart';

class EntregaEpiService {
  final ApiClient _api = ApiClient.instance;

  Future<List<EntregaEpi>> buscarTodas() => _buscar('epis/entregas');

  Future<List<EntregaEpi>> buscarMinhas() => _buscar('epis/entregas/minhas');

  Future<List<EntregaEpi>> _buscar(String path) async {
    final response = await _api.get(path);
    _api.requireStatus(response, const [200], fallback: 'Erro ao carregar entregas de EPIs.');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return json
        .map((item) => EntregaEpi.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> registrar({
    required int funcionarioId,
    required String nomeEpi,
    required int quantidade,
    required DateTime dataEntrega,
    String? observacoes,
  }) async {
    final response = await _api.post(
      'epis/entregas',
      body: {
        'funcionarioId': funcionarioId,
        'dataEntrega': _isoDate(dataEntrega),
        'observacoes': observacoes?.trim() ?? '',
        'itens': [
          {'nome': nomeEpi, 'quantidade': quantidade},
        ],
      },
    );
    _api.requireStatus(response, const [201], fallback: 'Não foi possível registrar a entrega.');
  }

  String _isoDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
