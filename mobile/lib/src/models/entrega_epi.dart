class EntregaEpiItem {
  final String nome;
  final int quantidade;

  const EntregaEpiItem({required this.nome, required this.quantidade});

  factory EntregaEpiItem.fromJson(Map<String, dynamic> json) => EntregaEpiItem(
        nome: json['nome'] as String? ?? '',
        quantidade: (json['quantidade'] as num?)?.toInt() ?? 0,
      );
}

class EntregaEpi {
  final int id;
  final int funcionarioId;
  final String funcionario;
  final DateTime dataEntrega;
  final String observacoes;
  final String epi;
  final int quantidade;
  final DateTime? dataValidade;
  final String ca;
  final List<EntregaEpiItem> itens;

  const EntregaEpi({
    required this.id,
    required this.funcionarioId,
    required this.funcionario,
    required this.dataEntrega,
    required this.observacoes,
    required this.epi,
    required this.quantidade,
    required this.dataValidade,
    required this.ca,
    required this.itens,
  });

  factory EntregaEpi.fromJson(Map<String, dynamic> json) => EntregaEpi(
        id: (json['id'] as num).toInt(),
        funcionarioId: (json['funcionarioId'] as num).toInt(),
        funcionario: json['funcionario'] as String? ?? '',
        dataEntrega: DateTime.parse(json['dataEntrega'] as String),
        observacoes: json['observacoes'] as String? ?? '',
        epi: json['epi'] as String? ?? '',
        quantidade: (json['quantidade'] as num?)?.toInt() ?? 0,
        dataValidade: json['dataValidade'] == null
            ? null
            : DateTime.parse(json['dataValidade'] as String),
        ca: json['ca'] as String? ?? '',
        itens: (json['itens'] as List<dynamic>? ?? const [])
            .map((item) => EntregaEpiItem.fromJson(item as Map<String, dynamic>))
            .toList(),
      );

  String get dataEntregaFormatada =>
      '${dataEntrega.day.toString().padLeft(2, '0')}/${dataEntrega.month.toString().padLeft(2, '0')}/${dataEntrega.year}';
}
