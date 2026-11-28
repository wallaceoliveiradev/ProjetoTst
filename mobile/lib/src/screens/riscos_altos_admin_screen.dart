import 'package:flutter/material.dart';

import '../models/risco_admin.dart';
import '../services/riscos_admin_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import '../widgets/status_badge.dart';

class RiscosAltosAdminScreen extends StatefulWidget {
  const RiscosAltosAdminScreen({super.key});

  @override
  State<RiscosAltosAdminScreen> createState() => _RiscosAltosAdminScreenState();
}

class _RiscosAltosAdminScreenState extends State<RiscosAltosAdminScreen> {
  late Future<List<RiscoAdmin>> _riscos;

  @override
  void initState() {
    super.initState();
    _riscos = RiscosAdminService().buscarAltosAtivos();
  }

  Future<void> _atualizar() async {
    final future = RiscosAdminService().buscarAltosAtivos();
    setState(() => _riscos = future);
    try {
      await future;
    } catch (_) {
      // O FutureBuilder apresenta a falha.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riscos altos ativos')),
    body: RefreshIndicator(
      onRefresh: _atualizar,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: FutureBuilder<List<RiscoAdmin>>(
              future: _riscos,
              builder: (context, snapshot) {
                final riscos = snapshot.data;
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'RISCOS · ADMINISTRAÇÃO',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.warning,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Riscos altos ativos',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Acompanhe os riscos de maior prioridade que permanecem ativos.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 20),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        riscos == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snapshot.hasError && riscos == null)
                      AppErrorState.fromError(
                        snapshot.error!,
                        onRetry: _atualizar,
                      )
                    else if (riscos == null || riscos.isEmpty)
                      const AppEmptyState(
                        title: 'Nenhum risco alto ativo encontrado.',
                        message: 'A lista será atualizada quando houver novos registros.',
                        icon: Icons.shield_outlined,
                      )
                    else
                      ...riscos.map((risco) => _RiscoAdminCard(risco: risco)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _RiscoAdminCard extends StatelessWidget {
  final RiscoAdmin risco;

  const _RiscoAdminCard({required this.risco});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  risco.risco,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Setor: ${risco.setor.isEmpty ? 'Não informado' : risco.setor}',
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(status: risco.nivel.name, label: risco.nivel.label),
              StatusBadge(status: risco.situacao, label: 'Ativo'),
            ],
          ),
        ],
      ),
    ),
  );
}
