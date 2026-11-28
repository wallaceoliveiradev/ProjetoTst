enum NivelRisco {
  desconhecido(0, 'Sem registro'),
  baixo(1, 'Baixo'),
  medio(2, 'Médio'),
  alto(3, 'Alto');

  const NivelRisco(this.prioridade, this.label);

  final int prioridade;
  final String label;

  static NivelRisco fromApi(Object? value) {
    final nivel = value?.toString().trim().toUpperCase().replaceAll('É', 'E');
    return switch (nivel) {
      'BAIXO' => NivelRisco.baixo,
      'MEDIO' => NivelRisco.medio,
      'ALTO' => NivelRisco.alto,
      _ => NivelRisco.desconhecido,
    };
  }
}

class RiscoUsuario {
  final int riscoId;
  final String setor;
  final String risco;
  final NivelRisco nivel;
  final String situacao;
  final String validade;
  final bool validadeValida;
  final bool validado;

  const RiscoUsuario({
    required this.riscoId,
    required this.setor,
    required this.risco,
    required this.nivel,
    required this.situacao,
    required this.validade,
    required this.validadeValida,
    required this.validado,
  });

  factory RiscoUsuario.fromJson(Map<String, dynamic> json) => RiscoUsuario(
    riscoId: (json['riscoId'] as num?)?.toInt() ?? 0,
    setor: json['setor']?.toString() ?? '',
    risco: json['risco']?.toString() ?? '',
    nivel: NivelRisco.fromApi(json['nivel']),
    situacao: json['situacao']?.toString() ?? '',
    validade: json['validade']?.toString() ?? '',
    validadeValida: json['validadeValida'] as bool? ?? false,
    validado: json['validado'] as bool? ?? false,
  );

  String get validadeFormatada {
    if (validade.isEmpty) return '—';
    final dateText = validade.length >= 10
        ? validade.substring(0, 10)
        : validade;
    final date = DateTime.tryParse(dateText);
    if (date == null) return validade;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  static NivelRisco maisAlto(Iterable<RiscoUsuario> riscos) {
    var highest = NivelRisco.desconhecido;
    for (final item in riscos) {
      if (item.nivel.prioridade > highest.prioridade) highest = item.nivel;
    }
    return highest;
  }
}
