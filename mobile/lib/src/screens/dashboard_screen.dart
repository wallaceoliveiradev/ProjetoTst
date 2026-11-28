import 'package:flutter/material.dart';

import '../models/dashboard.dart';
import '../models/usuario.dart';
import '../services/dashboard_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_error_state.dart';
import '../widgets/indicador_card.dart';
import 'epi_screen.dart';
import 'funcionario_screen.dart';
import 'riscos_altos_admin_screen.dart';
import 'treinamentos_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Usuario usuario;
  final VoidCallback onAbrirEntregas;
  final VoidCallback onAbrirAlertas;
  final Future<void> Function() onAtualizarAlertas;

  const DashboardScreen({
    super.key,
    required this.usuario,
    required this.onAbrirEntregas,
    required this.onAbrirAlertas,
    required this.onAtualizarAlertas,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Dashboard> _dados;

  @override
  void initState() {
    super.initState();
    _dados = _buscar();
  }

  Future<Dashboard> _buscar() => DashboardService().buscar();

  Future<void> _recarregar() async {
    final future = _buscar();
    setState(() => _dados = future);
    try {
      await future;
    } catch (_) {
      // O erro é apresentado no FutureBuilder.
    }
  }

  Future<void> _recarregarPainel() async {
    await Future.wait<void>([_recarregar(), widget.onAtualizarAlertas()]);
  }

  Future<void> _abrir(Widget screen) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _recarregarPainel();
  }

  String _percentual(double valor) => '${valor.toStringAsFixed(1)}%';

  String _data(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _horarioSaoPaulo(DateTime instante) {
    final horaLocal = instante.toUtc().subtract(const Duration(hours: 3));
    final hora = horaLocal.hour.toString().padLeft(2, '0');
    final minuto = horaLocal.minute.toString().padLeft(2, '0');
    return '${_data(horaLocal)} às $hora:$minuto';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Dashboard>(
    future: _dados,
    builder: (context, snapshot) {
      final data = snapshot.data;
      final escalaTexto = MediaQuery.textScalerOf(context).scale(1);

      return RefreshIndicator(
        onRefresh: _recarregarPainel,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Painel de Segurança do Trabalho',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Olá, ${widget.usuario.nome}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  if (data != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Referência: ${_data(data.dataReferencia)}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (snapshot.hasError)
                    AppErrorState.fromError(
                      snapshot.error!,
                      onRetry: _recarregarPainel,
                    ),
                  if (data != null) ...[
                    if (data.episProximosVencimento > 0) _avisoEpis(data),
                    _indicadores(data, escalaTexto),
                    const SizedBox(height: 20),
                    _paraAcompanhar(data),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Consulta gerada em ${_horarioSaoPaulo(data.geradoEm)} · Horário de São Paulo',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _recarregarPainel,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Atualizar'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _acessoRapido(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _avisoEpis(Dashboard data) {
    final unidade = data.episProximosVencimento == 1 ? 'unidade' : 'unidades';
    final verbo = data.episProximosVencimento == 1 ? 'vence' : 'vencem';
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withAlpha(70)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${data.episProximosVencimento} $unidade de EPI em estoque $verbo '
              'nos próximos ${data.diasAlertaEpi} dias.',
              style: const TextStyle(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }

  Widget _indicadores(Dashboard data, double escalaTexto) => LayoutBuilder(
    builder: (context, constraints) {
      final larguraMinima = escalaTexto > 1.25 ? 320.0 : 220.0;
      final colunas = (constraints.maxWidth / larguraMinima).floor().clamp(
        1,
        3,
      );
      final altura = (190 * escalaTexto).clamp(190.0, 360.0).toDouble();

      return GridView.count(
        crossAxisCount: colunas,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: altura,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          IndicadorCard(
            titulo: 'Treinamentos vencidos',
            valor: data.treinamentosVencidos,
            detalhe:
                '${_percentual(data.percentualTreinamentosVencidos)} dos ciclos atuais',
            icone: Icons.school,
            cor: AppColors.warning,
            onTap: () => _abrir(
              TreinamentosScreen(
                usuario: widget.usuario,
                apenasPendentes: true,
              ),
            ),
          ),
          IndicadorCard(
            titulo:
                'Unidades de EPI vencendo em até ${data.diasAlertaEpi} dias',
            valor: data.episProximosVencimento,
            detalhe:
                '${_percentual(data.percentualEpisProximosVencimento)} do saldo em estoque',
            icone: Icons.inventory_2,
            cor: AppColors.warning,
            onTap: () => _abrir(
              EpiScreen(
                usuario: widget.usuario,
                validadeNosProximosDias: data.diasAlertaEpi,
              ),
            ),
          ),
          IndicadorCard(
            titulo: 'Colaboradores com certificado válido',
            valor: data.colaboradoresCertificados,
            detalhe:
                '${_percentual(data.percentualColaboradoresCertificados)} dos colaboradores',
            icone: Icons.verified_user,
            cor: AppColors.success,
            onTap: () => _abrir(FuncionarioScreen(usuario: widget.usuario)),
          ),
          IndicadorCard(
            titulo: 'Riscos altos ativos',
            valor: data.riscosAltosAtivos,
            detalhe:
                '${_percentual(data.percentualRiscosAltosAtivos)} dos riscos ativos',
            icone: Icons.warning_amber_rounded,
            cor: AppColors.error,
            onTap: () => _abrir(const RiscosAltosAdminScreen()),
          ),
        ],
      );
    },
  );

  Widget _paraAcompanhar(Dashboard data) => Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            'Para acompanhar',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        _linhaAcompanhamento(
          icone: Icons.warning_amber_rounded,
          titulo: 'Riscos altos ativos',
          detalhe:
              '${data.riscosAltosAtivos} ativos · '
              '${data.riscosAltosAtivos > 0 ? 'Atenção' : 'Nenhum encontrado'}',
          onTap: () => _abrir(const RiscosAltosAdminScreen()),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        _linhaAcompanhamento(
          icone: Icons.school_outlined,
          titulo: 'Treinamentos vencidos',
          detalhe:
              '${data.treinamentosVencidos} ciclos · '
              '${data.treinamentosVencidos > 0 ? 'Vencidos' : 'Nenhum vencido'}',
          onTap: () => _abrir(
            TreinamentosScreen(usuario: widget.usuario, apenasPendentes: true),
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        _linhaAcompanhamento(
          icone: Icons.inventory_2_outlined,
          titulo: 'EPIs próximos do vencimento no estoque',
          detalhe:
              '${data.episProximosVencimento} unidades · '
              '${data.episProximosVencimento > 0 ? 'Atenção' : 'Nenhuma no período'}',
          onTap: () => _abrir(
            EpiScreen(
              usuario: widget.usuario,
              validadeNosProximosDias: data.diasAlertaEpi,
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    ),
  );

  Widget _linhaAcompanhamento({
    required IconData icone,
    required String titulo,
    required String detalhe,
    required VoidCallback onTap,
  }) => ListTile(
    minVerticalPadding: 10,
    leading: Icon(icone, color: AppColors.muted),
    title: Text(titulo),
    subtitle: Text(detalhe),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );

  Widget _acessoRapido() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Acesso rápido',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Acesse entregas de EPI e alertas administrativos.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final largura = constraints.maxWidth >= 600
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: largura,
                    child: OutlinedButton.icon(
                      onPressed: widget.onAbrirEntregas,
                      icon: const Icon(Icons.assignment_turned_in_outlined),
                      label: const Text('Entregas de EPI'),
                    ),
                  ),
                  SizedBox(
                    width: largura,
                    child: OutlinedButton.icon(
                      onPressed: widget.onAbrirAlertas,
                      icon: const Icon(Icons.notifications_outlined),
                      label: const Text('Alertas'),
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
}
