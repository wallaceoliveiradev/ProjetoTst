enum TipoSuporte {
  riscos('RISCOS', 'Riscos'),
  epis('EPIS', 'EPIs'),
  treinamentos('TREINAMENTOS', 'Treinamentos'),
  certificados('CERTIFICADOS', 'Certificados');

  const TipoSuporte(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TipoSuporte fromApi(Object? value) =>
      switch (value?.toString().trim().toUpperCase()) {
        'EPIS' => TipoSuporte.epis,
        'TREINAMENTOS' => TipoSuporte.treinamentos,
        'CERTIFICADOS' => TipoSuporte.certificados,
        _ => TipoSuporte.riscos,
      };
}

class MensagemSuporte {
  final int id;
  final int usuarioId;
  final String nomeUsuario;
  final String emailUsuario;
  final TipoSuporte tipo;
  final String mensagem;
  final DateTime criadaEm;
  final bool visualizada;

  const MensagemSuporte({
    required this.id,
    required this.usuarioId,
    required this.nomeUsuario,
    required this.emailUsuario,
    required this.tipo,
    required this.mensagem,
    required this.criadaEm,
    required this.visualizada,
  });

  factory MensagemSuporte.fromJson(Map<String, dynamic> json) =>
      MensagemSuporte(
        id: (json['id'] as num?)?.toInt() ?? 0,
        usuarioId: (json['usuarioId'] as num?)?.toInt() ?? 0,
        nomeUsuario: json['nomeUsuario']?.toString() ?? '',
        emailUsuario: json['emailUsuario']?.toString() ?? '',
        tipo: TipoSuporte.fromApi(json['tipo']),
        mensagem: json['mensagem']?.toString() ?? '',
        criadaEm:
            DateTime.tryParse(json['criadaEm']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        visualizada: json['visualizada'] as bool? ?? false,
      );
}
