class Funcionario {
  final int id;
  final String nome;
  final String email;
  final String perfil;
  final String cargo;
  final String status;

  const Funcionario({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    required this.cargo,
    required this.status,
  });

  bool get ativo => status.toUpperCase() == 'ATIVO';

  factory Funcionario.fromJson(Map<String, dynamic> json) => Funcionario(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String? ?? '',
        email: json['email'] as String? ?? '',
        perfil: json['perfil'] as String? ?? '',
        cargo: json['cargo'] as String? ?? '',
        status: json['status'] as String? ?? '',
      );
}
