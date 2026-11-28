import 'package:mobile/src/models/treinamento.dart';

class TreinamentoRealizado {
  final int id;
  final Treinamento treinamento;
  final int usuarioId;
  final String colaboradorNome;
  final DateTime dataConclusao;
  final DateTime dataVencimento;
  final String status;
  final String instrutor;
  final String certificadoNome;

  const TreinamentoRealizado({
    required this.id,
    required this.treinamento,
    required this.usuarioId,
    required this.colaboradorNome,
    required this.dataConclusao,
    required this.dataVencimento,
    required this.status,
    required this.instrutor,
    required this.certificadoNome,
  });

  bool get estaVencido => status.toUpperCase() == 'VENCIDO' ||
      dataVencimento.isBefore(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day));

  factory TreinamentoRealizado.fromJson(Map<String, dynamic> json) {
    final treinamento = Treinamento(
      id: (json['treinamentoId'] as num).toInt(),
      titulo: json['treinamentoNome'] as String? ?? '',
      norma: json['norma'] as String? ?? '',
      descricao: '',
      cargaHoraria: (json['cargaHoraria'] as num?)?.toInt() ?? 0,
      validadeMeses: (json['validadeAplicadaMeses'] as num?)?.toInt() ?? 0,
      participantes: 0,
      status: json['status']?.toString() ?? '',
      usuarioIds: const [],
    );
    return TreinamentoRealizado(
      id: (json['id'] as num).toInt(),
      treinamento: treinamento,
      usuarioId: (json['usuarioId'] as num).toInt(),
      colaboradorNome: json['colaboradorNome'] as String? ?? '',
      dataConclusao: DateTime.parse(json['dataConclusao'] as String),
      dataVencimento: DateTime.parse(json['dataVencimento'] as String),
      status: json['status'] as String? ?? '',
      instrutor: json['instrutor'] as String? ?? '',
      certificadoNome: json['certificadoNome'] as String? ?? '',
    );
  }

  String get dataFormatada => _formatar(dataConclusao);
  String get dataVencimentoFormatada => _formatar(dataVencimento);

  String _formatar(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}
