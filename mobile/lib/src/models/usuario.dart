class Usuario {
  final int id;
  final String nome;
  final String email;
  final String perfil;
  final String cargo;
  final String status;

  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    required this.cargo,
    required this.status,
  });

  bool get isAdmin => perfil.trim().toUpperCase() == 'ADMIN';

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String? ?? '',
        email: json['email'] as String? ?? '',
        perfil: json['perfil'] as String? ?? 'COLABORADOR',
        cargo: json['cargo'] as String? ?? '',
        status: json['status'] as String? ?? 'ATIVO',
      );
}
