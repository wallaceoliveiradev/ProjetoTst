import 'package:flutter/material.dart';

import '../models/funcionario.dart';
import '../models/treinamento_realizado.dart';
import '../models/usuario.dart';
import '../services/funcionario_service.dart';
import '../services/treinamento_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import '../widgets/status_badge.dart';

class FuncionarioScreen extends StatefulWidget {
  final Usuario usuario;

  const FuncionarioScreen({super.key, required this.usuario});

  @override
  State<FuncionarioScreen> createState() => _FuncionarioScreenState();
}

class _FuncionarioScreenState extends State<FuncionarioScreen> {
  late Future<List<Funcionario>> _funcionarios;

  @override
  void initState() {
    super.initState();
    _funcionarios = FuncionarioService().buscarFuncionarios();
  }

  Future<void> _atualizar() async {
    final future = FuncionarioService().buscarFuncionarios();
    setState(() => _funcionarios = future);
    try {
      await future;
    } catch (_) {
      // A falha é mostrada pelo FutureBuilder.
    }
  }

  Future<void> _mostrarHistorico(Funcionario funcionario) async {
    final future = TreinamentoService().buscarHistorico(
      usuarioId: funcionario.id,
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Treinamentos · ${funcionario.nome}'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: FutureBuilder<List<TreinamentoRealizado>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return AppErrorState.fromError(snapshot.error!);
              }
              final records = snapshot.data ?? [];
              if (records.isEmpty) {
                return const AppEmptyState(
                  title: 'Nenhuma conclusão registrada',
                  icon: Icons.school_outlined,
                );
              }
              return ListView.separated(
                itemCount: records.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final record = records[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(record.treinamento.titulo),
                    subtitle: Text(
                      'Status ${record.status} · Conclusão ${record.dataFormatada}\nVencimento ${record.dataVencimentoFormatada}',
                    ),
                    isThreeLine: true,
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.usuario.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acesso restrito')),
        body: const AppErrorState(
          message: 'Apenas administradores podem consultar colaboradores.',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Colaboradores')),
      body: FutureBuilder<List<Funcionario>>(
        future: _funcionarios,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return AppErrorState.fromError(
              snapshot.error!,
              onRetry: _atualizar,
            );
          }
          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return const AppEmptyState(
              title: 'Nenhum colaborador cadastrado',
              icon: Icons.people_outline,
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final user = users[index];
                  return Card(
                    child: ListTile(
                      onTap: () => _mostrarHistorico(user),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primarySoft,
                        child: Icon(
                          user.ativo ? Icons.person : Icons.person_off,
                          color: user.ativo
                              ? AppColors.success
                              : AppColors.muted,
                        ),
                      ),
                      title: Text(user.nome),
                      subtitle: Text(
                        '${user.email}\n${user.cargo.isEmpty ? 'Cargo não informado' : user.cargo} · ${user.status}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusBadge(status: user.status),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
