class Treinamento {
  final int id;
  final String titulo;
  final String norma;
  final String descricao;
  final int cargaHoraria;
  final int validadeMeses;
  final int participantes;
  final String status;
  final List<int> usuarioIds;

  const Treinamento({
    required this.id,
    required this.titulo,
    required this.norma,
    required this.descricao,
    required this.cargaHoraria,
    required this.validadeMeses,
    required this.participantes,
    required this.status,
    required this.usuarioIds,
  });

  factory Treinamento.fromJson(Map<String, dynamic> json) => Treinamento(
        id: (json['id'] as num).toInt(),
        titulo: json['nome'] as String? ?? '',
        norma: json['norma'] as String? ?? '',
        descricao: json['descricao'] as String? ?? '',
        cargaHoraria: (json['cargaHoraria'] as num?)?.toInt() ?? 0,
        validadeMeses: (json['validade'] as num?)?.toInt() ?? 0,
        participantes: (json['participantes'] as num?)?.toInt() ?? 0,
        status: json['status']?.toString() ?? '',
        usuarioIds: (json['usuarioIds'] as List<dynamic>? ?? const [])
            .whereType<num>()
            .map((value) => value.toInt())
            .toList(),
      );
}
