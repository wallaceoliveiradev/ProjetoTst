import 'dart:convert';

import '../models/epi.dart';
import 'api_client.dart';

class EpiService {
  final ApiClient _api = ApiClient.instance;

  Future<List<Epi>> buscarEpis({required bool administrador}) async {
    final response = await _api.get(administrador ? 'epis' : 'epis/catalogo');
    _api.requireStatus(response, const [200], fallback: 'Erro ao carregar EPIs.');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return json
        .map((item) => Epi.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
