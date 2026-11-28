import 'package:flutter/material.dart';

import '../models/resumo_funcionario.dart';
import '../models/usuario.dart';
import '../services/resumo_funcionario_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_error_state.dart';
import '../widgets/indicador_card.dart';
import '../widgets/riscos_dashboard_card.dart';
import 'historico_funcionario_screen.dart';
import 'minhas_entregas_screen.dart';
import 'epi_screen.dart';
import 'suporte_screen.dart';
import 'treinamentos_screen.dart';

class DashboardFuncionarioScreen extends StatefulWidget {
  final Usuario usuario;
  final VoidCallback? onAbrirRiscos;
  final VoidCallback? onAbrirMinhasEntregas;
  final VoidCallback? onAbrirSolicitarEpi;
  final VoidCallback? onAbrirSuporte;

  const DashboardFuncionarioScreen({
    super.key,
    required this.usuario,
    this.onAbrirRiscos,
    this.onAbrirMinhasEntregas,
    this.onAbrirSolicitarEpi,
    this.onAbrirSuporte,
  });

  @override
  State<DashboardFuncionarioScreen> createState() =>
      _DashboardFuncionarioScreenState();
}

class _DashboardFuncionarioScreenState
    extends State<DashboardFuncionarioScreen> {
  late Future<ResumoFuncionario> _dados;

  @override
  void initState() {
    super.initState();
    _dados = ResumoFuncionarioService().buscar();
  }

  Future<void> _atualizar() async {
    final future = ResumoFuncionarioService().buscar();
    setState(() => _dados = future);
    try {
      await future;
    } catch (_) {
      // O erro é mostrado no FutureBuilder.
    }
  }

  Future<void> _abrir(Widget screen) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _atualizar();
  }

  void _historico(ConsultaFuncionario tipo) => _abrir(
    HistoricoFuncionarioScreen(usuario: widget.usuario, consulta: tipo),
  );

  void _abrirMinhasEntregas() {
    final callback = widget.onAbrirMinhasEntregas;
    if (callback != null) {
      callback();
      return;
    }
    _abrir(MinhasEntregasScreen(usuario: widget.usuario));
  }

  void _solicitarEpi() {
    final callback = widget.onAbrirSolicitarEpi;
    if (callback != null) {
      callback();
      return;
    }
    _abrir(EpiScreen(usuario: widget.usuario));
  }

  void _pedirAjuda() {
    final callback = widget.onAbrirSuporte;
    if (callback != null) {
      callback();
      return;
    }
    _abrir(SuporteScreen(usuario: widget.usuario));
  }

  Widget _acoesRapidas(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ações rápidas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final largura = constraints.maxWidth >= 560
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: largura,
                    child: OutlinedButton.icon(
                      onPressed: _solicitarEpi,
                      icon: const Icon(Icons.health_and_safety_outlined),
                      label: const Text('Solicitar EPI'),
                    ),
                  ),
                  SizedBox(
                    width: largura,
                    child: OutlinedButton.icon(
                      onPressed: _pedirAjuda,
                      icon: const Icon(Icons.support_agent_outlined),
                      label: const Text('Pedir ajuda'),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<ResumoFuncionario>(
    future: _dados,
    builder: (context, snapshot) {
      final summary = snapshot.data;
      return RefreshIndicator(
        onRefresh: _atualizar,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Olá, ${widget.usuario.nome}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text('Acompanhe suas entregas de EPI e treinamentos.'),
                  const SizedBox(height: 16),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snapshot.hasError)
                    AppErrorState.fromError(
                      snapshot.error!,
                      onRetry: _atualizar,
                    ),
                  if (summary != null) ...[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final escalaTexto = MediaQuery.textScalerOf(context)
                            .scale(1);
                        final colunas =
                            constraints.maxWidth < 560 || escalaTexto > 1.25
                            ? 1
                            : 2;
                        final altura = (185 * escalaTexto)
                            .clamp(190.0, 360.0)
                            .toDouble();
                        return GridView.count(
                          crossAxisCount: colunas,
                          mainAxisExtent: altura,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            IndicadorCard(
                              titulo: 'EPIs recebidos',
                              valor: summary.totalEpisRecebidos,
                              icone: Icons.health_and_safety,
                              cor: AppColors.success,
                              onTap: _abrirMinhasEntregas,
                            ),
                            IndicadorCard(
                              titulo: 'Treinamentos pendentes',
                              valor: summary.pendentes.length,
                              icone: Icons.school,
                              cor: AppColors.warning,
                              onTap: () => _abrir(
                                TreinamentosScreen(
                                  usuario: widget.usuario,
                                  apenasPendentes: true,
                                ),
                              ),
                            ),
                            RiscosDashboardCard(
                              usuario: widget.usuario,
                              onTap: widget.onAbrirRiscos,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  _acoesRapidas(context),
                  const SizedBox(height: 20),
                  if (summary != null) ...[
                    const Text(
                      'Consultas',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.assignment_turned_in),
                      title: const Text('Histórico de EPIs'),
                      trailing: Text('${summary.entregas.length}'),
                      onTap: () => _historico(ConsultaFuncionario.entregas),
                    ),
                    ListTile(
                      leading: const Icon(Icons.fact_check),
                      title: const Text('Histórico de treinamentos'),
                      trailing: Text('${summary.realizados.length}'),
                      onTap: () =>
                          _historico(ConsultaFuncionario.historicoTreinamentos),
                    ),
                    ListTile(
                      leading: const Icon(Icons.school),
                      title: const Text('Treinamentos vinculados'),
                      trailing: Text('${summary.treinamentos.length}'),
                      onTap: () =>
                          _abrir(TreinamentosScreen(usuario: widget.usuario)),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _atualizar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Atualizar'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
