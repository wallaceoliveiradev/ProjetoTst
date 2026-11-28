import 'package:flutter/material.dart';

import '../models/risco_usuario.dart';
import '../models/usuario.dart';
import '../services/risco_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import '../widgets/status_badge.dart';
import 'suporte_screen.dart';

class RiscosScreen extends StatefulWidget {
  final Usuario usuario;
  final VoidCallback? onAbrirSuporte;

  const RiscosScreen({super.key, required this.usuario, this.onAbrirSuporte});

  @override
  State<RiscosScreen> createState() => _RiscosScreenState();
}

class _RiscosScreenState extends State<RiscosScreen> {
  late Future<List<RiscoUsuario>> _riscos;

  @override
  void initState() {
    super.initState();
    _riscos = RiscoService().buscarMinhasAssociacoes();
  }

  Future<void> _atualizar() async {
    final future = RiscoService().buscarMinhasAssociacoes();
    setState(() => _riscos = future);
    try {
      await future;
    } catch (_) {
      // O erro aparece no FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Riscos e segurança')),
    body: RefreshIndicator(
      onRefresh: _atualizar,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: FutureBuilder<List<RiscoUsuario>>(
            future: _riscos,
            builder: (context, snapshot) {
              final risks = snapshot.data;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 4),
                  Text(
                    'ÁREA DO COLABORADOR',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.warning,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Riscos e segurança',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Consulte as orientações de segurança da sua atividade e '
                    'comunique condições de risco ao responsável pela '
                    'Segurança do Trabalho.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Riscos associados',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      risks == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snapshot.hasError && risks == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: AppErrorState.fromError(
                        snapshot.error!,
                        onRetry: _atualizar,
                      ),
                    )
                  else if (risks == null || risks.isEmpty)
                    const AppEmptyState(
                      title: 'Nenhum risco foi associado ao seu perfil.',
                      message: 'Quando houver uma associação, ela aparecerá nesta lista.',
                      icon: Icons.shield_outlined,
                    )
                  else
                    ...risks.map((risk) => _RiscoCard(risco: risk)),
                  const SizedBox(height: 16),
                  _OrientacaoSegurancaCard(
                    onAbrirSuporte: () {
                      if (widget.onAbrirSuporte != null) {
                        widget.onAbrirSuporte!();
                      } else {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SuporteScreen(usuario: widget.usuario),
                          ),
                        );
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _RiscoCard extends StatelessWidget {
  final RiscoUsuario risco;

  const _RiscoCard({required this.risco});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            risco.risco.isEmpty ? 'Risco associado' : risco.risco,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 14,
            children: [
              _DadoRisco(rotulo: 'Setor', valor: _valor(risco.setor)),
              _DadoRisco(
                rotulo: 'Nível',
                valor: risco.nivel.label,
                badge: StatusBadge(
                  status: risco.nivel.name,
                  label: risco.nivel.label,
                ),
              ),
              _DadoRisco(
                rotulo: 'Situação',
                valor: _situacao(risco.situacao),
                badge: StatusBadge(
                  status: risco.situacao,
                  label: _situacao(risco.situacao),
                ),
              ),
              _DadoRisco(rotulo: 'Validade', valor: risco.validadeFormatada),
            ],
          ),
        ],
      ),
    ),
  );

  String _valor(String value) => value.isEmpty ? '—' : value;

  String _situacao(String value) => switch (value.trim().toUpperCase()) {
    'ATIVO' => 'Ativo',
    'INATIVO' => 'Inativo',
    _ => value.isEmpty ? '—' : value,
  };
}

class _DadoRisco extends StatelessWidget {
  final String rotulo;
  final String valor;
  final Widget? badge;

  const _DadoRisco({required this.rotulo, required this.valor, this.badge});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 120),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 5),
        badge ??
            Text(valor, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

class _OrientacaoSegurancaCard extends StatelessWidget {
  final VoidCallback onAbrirSuporte;

  const _OrientacaoSegurancaCard({required this.onAbrirSuporte});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 26,
          ),
          const SizedBox(height: 12),
          Text(
            'Identificou uma situação de risco?',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Interrompa a atividade se houver risco imediato e comunique '
            'seu gestor ou a equipe de Segurança do Trabalho.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAbrirSuporte,
            icon: const Icon(Icons.support_agent),
            label: const Text('Contatar o suporte'),
          ),
        ],
      ),
    ),
  );
}
