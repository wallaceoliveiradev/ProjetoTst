class SolicitacaoEpi {
  final int id;
  final int usuarioId;
  final String nomeUsuario;
  final String emailUsuario;
  final String tipo;
  final String epi;
  final int quantidade;
  final String motivo;
  final DateTime criadaEm;
  final bool visualizada;

  const SolicitacaoEpi({
    required this.id,
    required this.usuarioId,
    required this.nomeUsuario,
    required this.emailUsuario,
    required this.tipo,
    required this.epi,
    required this.quantidade,
    required this.motivo,
    required this.criadaEm,
    required this.visualizada,
  });

  bool get devolucao => tipo.toUpperCase() == 'DEVOLUCAO';

  factory SolicitacaoEpi.fromJson(Map<String, dynamic> json) => SolicitacaoEpi(
    id: (json['id'] as num).toInt(),
    usuarioId: (json['usuarioId'] as num).toInt(),
    nomeUsuario: json['nomeUsuario'] as String? ?? '',
    emailUsuario: json['emailUsuario'] as String? ?? '',
    tipo: json['tipo'] as String? ?? 'SOLICITACAO',
    epi: json['epi'] as String? ?? '',
    quantidade: (json['quantidade'] as num?)?.toInt() ?? 0,
    motivo: json['motivo'] as String? ?? '',
    criadaEm: DateTime.parse(json['criadaEm'] as String),
    visualizada: json['visualizada'] as bool? ?? false,
  );
}
