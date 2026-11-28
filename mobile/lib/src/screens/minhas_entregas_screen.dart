import 'package:flutter/material.dart';

import '../models/entrega_epi.dart';
import '../models/usuario.dart';
import '../services/entrega_epi_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';

/// Employee view of GET /api/epis/entregas/minhas.
class MinhasEntregasScreen extends StatefulWidget {
  final Usuario usuario;

  const MinhasEntregasScreen({super.key, required this.usuario});

  @override
  State<MinhasEntregasScreen> createState() => _MinhasEntregasScreenState();
}

class _MinhasEntregasScreenState extends State<MinhasEntregasScreen> {
  late Future<List<EntregaEpi>> _entregas;

  @override
  void initState() {
    super.initState();
    _entregas = EntregaEpiService().buscarMinhas();
  }

  Future<void> _atualizar() async {
    final future = EntregaEpiService().buscarMinhas();
    setState(() => _entregas = future);
    try {
      await future;
    } catch (_) {
      // A falha aparece no FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Minhas entregas de EPI')),
    body: FutureBuilder<List<EntregaEpi>>(
      future: _entregas,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AppErrorState.fromError(snapshot.error!, onRetry: _atualizar);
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
                          title: 'Você ainda não recebeu EPIs',
                          icon: Icons.health_and_safety_outlined,
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _EntregaCard(entrega: items[index]),
                    ),
            ),
          ),
        );
      },
    ),
  );
}

class _EntregaCard extends StatelessWidget {
  final EntregaEpi entrega;

  const _EntregaCard({required this.entrega});

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: AppColors.primarySoft,
        foregroundColor: AppColors.success,
        child: Icon(Icons.health_and_safety),
      ),
      title: Text(
        entrega.epi,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        'Entregue em ${entrega.dataEntregaFormatada} · ${entrega.quantidade} un.'
        '${entrega.ca.isEmpty ? '' : '\nCA: ${entrega.ca}'}'
        '${entrega.observacoes.isEmpty ? '' : '\n${entrega.observacoes}'}',
      ),
      isThreeLine: entrega.ca.isNotEmpty || entrega.observacoes.isNotEmpty,
    ),
  );
}
