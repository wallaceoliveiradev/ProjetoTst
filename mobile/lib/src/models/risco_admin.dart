import 'risco_usuario.dart';

class RiscoAdmin {
  final int id;
  final String setor;
  final String risco;
  final NivelRisco nivel;
  final String situacao;

  const RiscoAdmin({
    required this.id,
    required this.setor,
    required this.risco,
    required this.nivel,
    required this.situacao,
  });

  factory RiscoAdmin.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! num || !id.isFinite || id != id.roundToDouble()) {
      throw const FormatException('O risco retornado não possui um ID válido.');
    }

    final setor = json['setor'];
    final risco = json['risco'];
    final nivel = NivelRisco.fromApi(json['nivel']);
    final situacao = json['situacao'];
    if (setor is! String || risco is! String || situacao is! String) {
      throw const FormatException(
        'A API retornou dados incompletos para um risco.',
      );
    }
    if (nivel == NivelRisco.desconhecido) {
      throw const FormatException('A API retornou um nível de risco inválido.');
    }

    return RiscoAdmin(
      id: id.toInt(),
      setor: setor,
      risco: risco,
      nivel: nivel,
      situacao: situacao,
    );
  }
}
