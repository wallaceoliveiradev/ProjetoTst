import 'package:flutter/material.dart';

import '../models/entrega_epi.dart';
import '../models/solicitacao_epi.dart';
import '../models/usuario.dart';
import '../services/entrega_epi_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import 'registrar_entrega_screen.dart';

/// Admin view for the API's EPI delivery records.
class EntregasScreen extends StatefulWidget {
  final Usuario usuario;
  final SolicitacaoEpi? solicitacao;

  const EntregasScreen({super.key, required this.usuario, this.solicitacao});

  @override
  State<EntregasScreen> createState() => _EntregasScreenState();
}

class _EntregasScreenState extends State<EntregasScreen> {
  late Future<List<EntregaEpi>> _entregas;

  @override
  void initState() {
    super.initState();
    _entregas = EntregaEpiService().buscarTodas();
  }

  Future<void> _atualizar() async {
    final future = EntregaEpiService().buscarTodas();
    setState(() => _entregas = future);
    try {
      await future;
    } catch (_) {
      // A falha aparece no FutureBuilder.
    }
  }

  Future<void> _registrar() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RegistrarEntregaScreen(
          funcionarioId: widget.solicitacao?.devolucao == false
              ? widget.solicitacao!.usuarioId
              : null,
          nomeEpi: widget.solicitacao?.devolucao == false
              ? widget.solicitacao!.epi
              : null,
          quantidade: widget.solicitacao?.devolucao == false
              ? widget.solicitacao!.quantidade
              : null,
          motivo: widget.solicitacao?.devolucao == false
              ? widget.solicitacao!.motivo
              : null,
        ),
      ),
    );
    if (saved == true && mounted) await _atualizar();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.usuario.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acesso restrito')),
        body: const AppErrorState(
          message: 'Apenas administradores podem consultar todas as entregas.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.solicitacao?.devolucao == true
              ? 'Histórico de entregas'
              : 'Entregas de EPI',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _registrar,
        icon: const Icon(Icons.add),
        label: const Text('Registrar entrega'),
      ),
      body: Column(
        children: [
          if (widget.solicitacao != null)
            Card(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ListTile(
                leading: Icon(
                  widget.solicitacao!.devolucao
                      ? Icons.assignment_return_outlined
                      : Icons.add_shopping_cart_outlined,
                ),
                title: Text(
                  '${widget.solicitacao!.devolucao ? 'Devolução' : 'Solicitação'}: '
                  '${widget.solicitacao!.epi} · ${widget.solicitacao!.quantidade} un.',
                ),
                subtitle: Text(
                  '${widget.solicitacao!.nomeUsuario}\nMotivo: ${widget.solicitacao!.motivo}',
                ),
                isThreeLine: true,
              ),
            ),
          Expanded(
            child: FutureBuilder<List<EntregaEpi>>(
              future: _entregas,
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

                final items = snapshot.requireData;
                return RefreshIndicator(
                  onRefresh: _atualizar,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1000),
                      child: items.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: const [
                                SizedBox(height: 180),
                                AppEmptyState(
                                  title: 'Ainda não há entregas registradas',
                                  icon: Icons.assignment_turned_in_outlined,
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                88,
                              ),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) => _EntregaCard(
                                entrega: items[index],
                                administrador: true,
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EntregaCard extends StatelessWidget {
  final EntregaEpi entrega;
  final bool administrador;

  const _EntregaCard({required this.entrega, required this.administrador});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.health_and_safety, color: AppColors.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entrega.epi,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Chip(label: Text('${entrega.quantidade} un.')),
            ],
          ),
          Text('Data da entrega: ${entrega.dataEntregaFormatada}'),
          if (administrador) Text('Colaborador: ${entrega.funcionario}'),
          if (entrega.ca.isNotEmpty) Text('CA: ${entrega.ca}'),
          if (entrega.observacoes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Observações: ${entrega.observacoes}'),
          ],
        ],
      ),
    ),
  );
}
