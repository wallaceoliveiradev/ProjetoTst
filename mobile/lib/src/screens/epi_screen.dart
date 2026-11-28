import 'package:flutter/material.dart';

import '../models/epi.dart';
import '../models/usuario.dart';
import '../services/api_client.dart';
import '../services/api_config.dart';
import '../services/epi_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import '../widgets/status_badge.dart';
import 'epi_detalhe_screen.dart';

class EpiScreen extends StatefulWidget {
  final Usuario usuario;
  final int? validadeNosProximosDias;
  final bool apenasEstoqueBaixo;

  const EpiScreen({
    super.key,
    required this.usuario,
    this.validadeNosProximosDias,
    this.apenasEstoqueBaixo = false,
  });

  @override
  State<EpiScreen> createState() => _EpiScreenState();
}

class _EpiScreenState extends State<EpiScreen> {
  late Future<List<Epi>> _epis;

  @override
  void initState() {
    super.initState();
    _epis = _buscar();
  }

  Future<List<Epi>> _buscar() =>
      EpiService().buscarEpis(administrador: widget.usuario.isAdmin);

  Future<void> _atualizar() async {
    final future = _buscar();
    setState(() => _epis = future);
    try {
      await future;
    } catch (_) {
      // O FutureBuilder apresenta a falha.
    }
  }

  Future<void> _abrir(Epi epi) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EpiDetalheScreen(epi: epi, usuario: widget.usuario),
      ),
    );
  }

  String? _arquivoImagem(String nomeEpi) {
    final nome = _normalizar(nomeEpi);
    if (nome.contains('mascara') && nome.contains('solda')) {
      return 'mascaraParaSolda.jpg';
    }
    if (nome.contains('pff2') ||
        (nome.contains('mascara') && nome.contains('respir'))) {
      return 'pff2.jpg';
    }
    if (nome.contains('protetor') && nome.contains('auricular')) {
      return nome.contains('concha') ? 'concha.jpg' : 'ProtetorAuricular.jpg';
    }
    if (nome.contains('concha')) return 'concha.jpg';
    if (nome.contains('oculo')) return 'oculos.jpg';
    if (nome.contains('capacete')) return 'capacete.jpg';
    if (nome.contains('luva')) return 'luva.jpg';
    if (nome.contains('botina') || nome.contains('calcado')) {
      return 'botina.jpg';
    }
    if (nome.contains('cinturao') || nome.contains('travaqueda')) {
      return 'cinturaoDeSeguranca.jpg';
    }
    if (nome.contains('macacao')) return 'macacaoDeProtecao.jpg';
    if (nome.contains('avental')) return 'aventalDeRaspa.jpg';
    return null;
  }

  String _normalizar(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[áàâãä]'), 'a')
      .replaceAll(RegExp(r'[éèêë]'), 'e')
      .replaceAll(RegExp(r'[íìîï]'), 'i')
      .replaceAll(RegExp(r'[óòôõö]'), 'o')
      .replaceAll(RegExp(r'[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  Widget _iconeEpi() => const CircleAvatar(
    backgroundColor: AppColors.primarySoft,
    child: Icon(Icons.health_and_safety, color: AppColors.success),
  );

  Widget _imagemEpi(Epi epi) {
    final arquivo = _arquivoImagem(epi.nome);
    if (arquivo == null) return _iconeEpi();

    final apiUri = Uri.parse(ApiConfig.baseUrl);
    final imagemUri = apiUri.replace(path: '/imagens/$arquivo');
    return SizedBox.square(
      dimension: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          imagemUri.toString(),
          headers: ApiClient.instance.headers(json: false),
          fit: BoxFit.cover,
          cacheWidth: 144,
          cacheHeight: 144,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : _iconeEpi(),
          errorBuilder: (context, error, stackTrace) => _iconeEpi(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.usuario.isAdmin ? 'Estoque de EPIs' : 'Catálogo de EPIs',
      ),
    ),
    body: FutureBuilder<List<Epi>>(
      future: _epis,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AppErrorState.fromError(snapshot.error!, onRetry: _atualizar);
        }

        final all = snapshot.requireData;
        final filtered = all.where((epi) {
          if (widget.validadeNosProximosDias != null) {
            if (widget.usuario.isAdmin && (epi.quantidade ?? 0) <= 0) {
              return false;
            }
            final validade = epi.validade;
            if (validade == null) return false;
            final hoje = DateTime.now();
            final hojeSemHora = DateTime(hoje.year, hoje.month, hoje.day);
            final diasRestantes = validade.difference(hojeSemHora).inDays;
            if (diasRestantes < 0 ||
                diasRestantes > widget.validadeNosProximosDias!) {
              return false;
            }
          }
          if (widget.apenasEstoqueBaixo && (epi.quantidade ?? 0) > 2) {
            return false;
          }
          return true;
        }).toList();
        final totalUnidades = filtered.fold<int>(
          0,
          (total, epi) => total + (epi.quantidade ?? 0),
        );

        return RefreshIndicator(
          onRefresh: _atualizar,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: 180),
                        AppEmptyState(
                          title: widget.validadeNosProximosDias == null
                              ? 'Nenhum EPI encontrado'
                              : 'Nenhuma unidade de EPI vence nos próximos ${widget.validadeNosProximosDias} dias',
                          message: widget.validadeNosProximosDias == null
                              ? 'Tente novamente mais tarde ou ajuste os filtros.'
                              : 'A consulta considera apenas EPIs com saldo positivo em estoque.',
                          icon: widget.validadeNosProximosDias == null
                              ? Icons.health_and_safety_outlined
                              : Icons.inventory_2_outlined,
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount:
                          filtered.length +
                          (widget.validadeNosProximosDias != null ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        if (widget.validadeNosProximosDias != null &&
                            index == 0) {
                          final unidades = totalUnidades == 1
                              ? 'unidade em estoque vence'
                              : 'unidades em estoque vencem';
                          return Card(
                            child: ListTile(
                              leading: const Icon(
                                Icons.inventory_2_outlined,
                                color: AppColors.warning,
                              ),
                              title: Text(
                                '$totalUnidades $unidades nos próximos '
                                '${widget.validadeNosProximosDias} dias.',
                              ),
                            ),
                          );
                        }
                        final indiceEpi = widget.validadeNosProximosDias != null
                            ? index - 1
                            : index;
                        final epi = filtered[indiceEpi];
                        return Card(
                          color: epi.vencido
                              ? AppColors.error.withAlpha(12)
                              : null,
                          child: ListTile(
                            onTap: () => _abrir(epi),
                            leading: _imagemEpi(epi),
                            title: Text(
                              epi.nome,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${epi.categoria}\nCA: ${epi.ca}'
                              '${widget.usuario.isAdmin ? '\nEstoque: ${epi.quantidade ?? 0} un. · Validade: ${epi.validadeFormatada}' : ''}',
                            ),
                            isThreeLine: widget.usuario.isAdmin,
                            trailing: epi.vencido
                                ? const StatusBadge(
                                    status: 'VENCIDO',
                                    label: 'Vencido',
                                  )
                                : const Icon(Icons.chevron_right),
                          ),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    ),
  );
}
