import 'dart:convert';

import '../models/dashboard.dart';
import 'api_client.dart';

class DashboardService {
  final ApiClient _api = ApiClient.instance;

  Future<Dashboard> buscar({int diasAlertaEpi = 30}) async {
    final response = await _api.get(
      'dashboard',
      queryParameters: {'diasAlertaEpi': '$diasAlertaEpi'},
    );
    _api.requireStatus(response, const [
      200,
    ], fallback: 'Não foi possível carregar o painel.');
    return Dashboard.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }
}
