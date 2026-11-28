class Epi {
  final int? id;
  final String nome;
  final String categoria;
  final DateTime? dataEntrada;
  final int? quantidade;
  final DateTime? validade;
  final String ca;

  const Epi({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.dataEntrada,
    required this.quantidade,
    required this.validade,
    required this.ca,
  });

  bool get vencido {
    final data = validade;
    if (data == null) return false;
    final hoje = DateTime.now();
    return data.isBefore(DateTime(hoje.year, hoje.month, hoje.day));
  }

  String get validadeFormatada {
    final data = validade;
    if (data == null) return 'Não informada';
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  factory Epi.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) {
      final value = json[key];
      return value == null ? null : DateTime.parse(value as String);
    }

    final rawId = json['id'];
    final rawQuantity = json['quantidade'];
    return Epi(
      id: rawId is num ? rawId.toInt() : null,
      nome: json['nome'] as String? ?? '',
      categoria: json['categoria'] as String? ?? '',
      dataEntrada: date('dataEntrada'),
      quantidade: rawQuantity is num ? rawQuantity.toInt() : null,
      validade: date('validade'),
      ca: json['ca'] as String? ?? '',
    );
  }
}
