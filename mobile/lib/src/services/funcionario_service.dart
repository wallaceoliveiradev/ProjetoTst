import 'dart:convert';

import '../models/funcionario.dart';
import 'api_client.dart';

class FuncionarioService {
  final ApiClient _api = ApiClient.instance;

  Future<List<Funcionario>> buscarFuncionarios() async {
    final response = await _api.get('usuarios');
    _api.requireStatus(response, const [200], fallback: 'Erro ao carregar usuários.');
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return json
        .map((item) => Funcionario.fromJson(item as Map<String, dynamic>))
        .where((usuario) => usuario.perfil.toUpperCase() == 'COLABORADOR')
        .toList();
  }

  Future<List<Funcionario>> buscarColaboradoresAtivos() async =>
      (await buscarFuncionarios()).where((usuario) => usuario.ativo).toList();
}
