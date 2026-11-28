import 'package:flutter/material.dart';

import '../models/resumo_funcionario.dart';
import '../models/treinamento_realizado.dart';
import '../models/usuario.dart';
import '../services/resumo_funcionario_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import '../widgets/status_badge.dart';

enum ConsultaFuncionario { entregas, historicoTreinamentos }

class HistoricoFuncionarioScreen extends StatefulWidget {
  final Usuario usuario;
  final ConsultaFuncionario consulta;

  const HistoricoFuncionarioScreen({
    super.key,
    required this.usuario,
    required this.consulta,
  });

  @override
  State<HistoricoFuncionarioScreen> createState() =>
      _HistoricoFuncionarioScreenState();
}

class _HistoricoFuncionarioScreenState
    extends State<HistoricoFuncionarioScreen> {
  late Future<ResumoFuncionario> _dados;
  final _busca = TextEditingController();
  DateTimeRange? _periodo;

  String get _titulo => widget.consulta == ConsultaFuncionario.entregas
      ? 'Histórico de EPIs'
      : 'Histórico de treinamentos';

  @override
  void initState() {
    super.initState();
    _dados = ResumoFuncionarioService().buscar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _atualizar() async {
    final future = ResumoFuncionarioService().buscar();
    setState(() => _dados = future);
    try {
      await future;
    } catch (_) {
      // A falha é mostrada no FutureBuilder.
    }
  }

  bool _corresponde(String nome, DateTime data) {
    final day = DateTime(data.year, data.month, data.day);
    return nome.toLowerCase().contains(_busca.text.trim().toLowerCase()) &&
        (_periodo == null ||
            (!day.isBefore(_periodo!.start) && !day.isAfter(_periodo!.end)));
  }

  Future<void> _escolherPeriodo() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _periodo,
    );
    if (selected != null && mounted) setState(() => _periodo = selected);
  }

  String _data(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  List<Widget> _registros(ResumoFuncionario summary) {
    if (widget.consulta == ConsultaFuncionario.entregas) {
      final deliveries =
          summary.entregas
              .where((item) => _corresponde(item.epi, item.dataEntrega))
              .toList()
            ..sort((a, b) => b.dataEntrega.compareTo(a.dataEntrega));
      return [
        for (final delivery in deliveries)
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.health_and_safety,
                color: AppColors.success,
              ),
              title: Text(delivery.epi),
              subtitle: Text(
                '${_data(delivery.dataEntrega)} · ${delivery.quantidade} un.'
                '${delivery.ca.isEmpty ? '' : '\nCA: ${delivery.ca}'}'
                '${delivery.observacoes.isEmpty ? '' : '\n${delivery.observacoes}'}',
              ),
              isThreeLine:
                  delivery.ca.isNotEmpty || delivery.observacoes.isNotEmpty,
            ),
          ),
      ];
    }

    final records =
        summary.realizados
            .where(
              (record) =>
                  _corresponde(record.treinamento.titulo, record.dataConclusao),
            )
            .toList()
          ..sort((a, b) => b.dataConclusao.compareTo(a.dataConclusao));
    return [for (final record in records) _TrainingHistoryCard(record: record)];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_titulo)),
    body: FutureBuilder<ResumoFuncionario>(
      future: _dados,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AppErrorState.fromError(snapshot.error!, onRetry: _atualizar);
        }
        final items = _registros(snapshot.requireData);
        return RefreshIndicator(
          onRefresh: _atualizar,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    controller: _busca,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: widget.consulta == ConsultaFuncionario.entregas
                          ? 'Buscar EPI'
                          : 'Buscar treinamento',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _escolherPeriodo,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _periodo == null
                              ? 'Todo o período'
                              : '${_data(_periodo!.start)} a ${_data(_periodo!.end)}',
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _busca.clear();
                          _periodo = null;
                        }),
                        child: const Text('Limpar filtros'),
                      ),
                    ],
                  ),
                  if (items.isEmpty)
                    const AppEmptyState(
                      title: 'Nenhum registro encontrado',
                      message:
                          'Tente ajustar a busca ou o período selecionado.',
                      icon: Icons.history,
                    ),
                  ...items,
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _TrainingHistoryCard extends StatelessWidget {
  final TreinamentoRealizado record;

  const _TrainingHistoryCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final status = record.status.toUpperCase();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.school, color: AppColors.success),
        title: Text(record.treinamento.titulo),
        subtitle: Text(
          'Conclusão ${record.dataFormatada} · Vencimento ${record.dataVencimentoFormatada}'
          '${record.instrutor.isEmpty ? '' : '\nInstrutor: ${record.instrutor}'}',
        ),
        isThreeLine: true,
        trailing: StatusBadge(status: status),
      ),
    );
  }
}
