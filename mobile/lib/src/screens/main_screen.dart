import 'dart:async';

import 'package:flutter/material.dart';

import '../models/mensagem_suporte.dart';
import '../models/solicitacao_epi.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../services/suporte_service.dart';
import '../services/solicitacao_epi_service.dart';
import '../theme/app_theme.dart';
import 'cadastrar_treinamento_screen.dart';
import 'dashboard_funcionario_screen.dart';
import 'dashboard_screen.dart';
import 'entregas_screen.dart';
import 'epi_screen.dart';
import 'funcionario_screen.dart';
import 'historico_funcionario_screen.dart';
import 'login_screen.dart';
import 'minhas_entregas_screen.dart';
import 'riscos_screen.dart';
import 'suporte_screen.dart';
import 'treinamentos_screen.dart';

class MainScreen extends StatefulWidget {
  final Usuario usuario;

  const MainScreen({super.key, required this.usuario});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  Usuario get usuario => widget.usuario;
  int _revision = 0;
  late Future<List<MensagemSuporte>> _mensagensSuporte;
  late Future<List<SolicitacaoEpi>> _solicitacoesEpi;
  Timer? _timerAlertas;
  String _titulo = 'Início';

  @override
  void initState() {
    super.initState();
    _mensagensSuporte = _buscarMensagensSuporte();
    _solicitacoesEpi = _buscarSolicitacoesEpi();
    if (usuario.isAdmin) {
      _timerAlertas = Timer.periodic(
        const Duration(seconds: 30),
        (_) => unawaited(_atualizarAlertasAdmin()),
      );
    }
  }

  @override
  void dispose() {
    _timerAlertas?.cancel();
    super.dispose();
  }

  Future<List<MensagemSuporte>> _buscarMensagensSuporte() =>
      usuario.isAdmin ? SuporteService().listarParaAdmin() : Future.value([]);

  Future<List<SolicitacaoEpi>> _buscarSolicitacoesEpi() => usuario.isAdmin
      ? SolicitacaoEpiService().listarParaAdmin()
      : Future.value([]);

  Future<void> _atualizarAlertasAdmin() async {
    if (!usuario.isAdmin || !mounted) return;
    final mensagens = _buscarMensagensSuporte();
    final solicitacoes = _buscarSolicitacoesEpi();
    setState(() {
      _mensagensSuporte = mensagens;
      _solicitacoesEpi = solicitacoes;
    });
    try {
      await Future.wait<Object>([mensagens, solicitacoes]);
    } catch (_) {
      // Os indicadores do sino mostram apenas os dados que foram carregados.
    }
  }

  RiscosScreen _telaRiscos() => RiscosScreen(
    usuario: usuario,
    onAbrirSuporte: () => _abrirSuporte(fecharMenu: false),
  );

  Future<void> _abrirSuporte({bool fecharMenu = true}) => _abrir(
    'Suporte',
    SuporteScreen(usuario: usuario),
    fecharMenu: fecharMenu,
  );

  String get _iniciais {
    final partes = usuario.nome.trim().split(RegExp(r'\s+'));
    if (partes.isEmpty || partes.first.isEmpty) return '?';
    return partes.length == 1
        ? partes.first.characters.first.toUpperCase()
        : '${partes.first.characters.first}${partes.last.characters.first}'
              .toUpperCase();
  }

  Future<void> _abrir(
    String titulo,
    Widget tela, {
    bool fecharMenu = true,
  }) async {
    final navigator = Navigator.of(context);
    if (fecharMenu) navigator.pop();
    setState(() => _titulo = titulo);
    await navigator.push<void>(MaterialPageRoute<void>(builder: (_) => tela));
    if (!mounted) return;
    setState(() {
      _titulo = 'Início';
      _revision++;
    });
    if (usuario.isAdmin) await _atualizarAlertasAdmin();
  }

  void _sair() {
    AuthService().logout();
    Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulo),
        actions: [
          if (usuario.isAdmin) _botaoAlertasSuporte(),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: '${usuario.nome} · ${usuario.cargo}',
              child: CircleAvatar(
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.text,
                child: Text(
                  _iniciais,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: _menu(context),
      body: usuario.isAdmin
          ? DashboardScreen(
              key: ValueKey(_revision),
              usuario: usuario,
              onAbrirEntregas: () => _abrir(
                'Entregas de EPI',
                EntregasScreen(usuario: usuario),
                fecharMenu: false,
              ),
              onAbrirAlertas: _abrirAlertasAdmin,
              onAtualizarAlertas: _atualizarAlertasAdmin,
            )
          : DashboardFuncionarioScreen(
              key: ValueKey(_revision),
              usuario: usuario,
              onAbrirRiscos: () =>
                  _abrir('Riscos', _telaRiscos(), fecharMenu: false),
              onAbrirMinhasEntregas: () => _abrir(
                'Minhas entregas',
                MinhasEntregasScreen(usuario: usuario),
                fecharMenu: false,
              ),
              onAbrirSolicitarEpi: () => _abrir(
                'Catálogo de EPIs',
                EpiScreen(usuario: usuario),
                fecharMenu: false,
              ),
              onAbrirSuporte: () => _abrirSuporte(fecharMenu: false),
            ),
    );
  }

  Widget _botaoAlertasSuporte() => FutureBuilder<List<MensagemSuporte>>(
    future: _mensagensSuporte,
    builder: (context, snapshot) {
      final suporteNaoVisualizadas =
          snapshot.data?.where((mensagem) => !mensagem.visualizada).length ?? 0;
      return FutureBuilder<List<SolicitacaoEpi>>(
        future: _solicitacoesEpi,
        builder: (context, solicitacoesSnapshot) {
          final epiNaoVisualizados =
              solicitacoesSnapshot.data
                  ?.where((solicitacao) => !solicitacao.visualizada)
                  .length ??
              0;
          final total = suporteNaoVisualizadas + epiNaoVisualizados;
          return IconButton(
            tooltip: total == 0 ? 'Alertas' : '$total alertas não visualizados',
            onPressed: _abrirAlertasAdmin,
            icon: Badge(
              isLabelVisible: total > 0,
              label: Text('$total'),
              child: const Icon(Icons.notifications_outlined),
            ),
          );
        },
      );
    },
  );

  Future<void> _abrirAlertasAdmin() async {
    try {
      final alertas = await Future.wait<Object>([
        _mensagensSuporte,
        _solicitacoesEpi,
      ]);
      if (!mounted) return;
      final mensagens = (alertas[0] as List<MensagemSuporte>)
          .where((mensagem) => !mensagem.visualizada)
          .toList();
      final solicitacoes = (alertas[1] as List<SolicitacaoEpi>)
          .where((solicitacao) => !solicitacao.visualizada)
          .toList();
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.72,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Alertas',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (solicitacoes.isEmpty && mensagens.isEmpty)
                  const ListTile(
                    leading: Icon(Icons.notifications_none),
                    title: Text('Nenhum alerta pendente.'),
                  ),
                for (final pedido in solicitacoes)
                  ListTile(
                    leading: Icon(
                      pedido.devolucao
                          ? Icons.assignment_return_outlined
                          : Icons.add_shopping_cart_outlined,
                    ),
                    title: Text(
                      '${pedido.devolucao ? 'Devolução' : 'Solicitação'} de ${pedido.epi}',
                    ),
                    subtitle: Text(
                      '${pedido.nomeUsuario} · ${pedido.quantidade} un.\nMotivo: ${pedido.motivo}',
                    ),
                    isThreeLine: true,
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      try {
                        await SolicitacaoEpiService().marcarComoVisualizada(
                          pedido.id,
                        );
                      } catch (_) {
                        // Still routes the administrator to the requested delivery view.
                      }
                      if (!mounted) return;
                      await _abrir(
                        'Entregas de EPI',
                        EntregasScreen(usuario: usuario, solicitacao: pedido),
                        fecharMenu: false,
                      );
                    },
                  ),
                for (final mensagem in mensagens)
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined),
                    title: Text('Suporte · ${mensagem.tipo.label}'),
                    subtitle: Text(
                      '${mensagem.nomeUsuario}\n${mensagem.mensagem}',
                    ),
                    isThreeLine: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _abrirSuporte(fecharMenu: false);
                    },
                  ),
              ],
            ),
          ),
        ),
      );
      if (mounted) await _atualizarAlertasAdmin();
    } catch (_) {
      if (!mounted) return;
      await _abrirSuporte(fecharMenu: false);
    }
  }

  Widget _menu(BuildContext context) {
    final destino = _titulo;
    final larguraTela = MediaQuery.sizeOf(context).width;
    return Drawer(
      width: larguraTela < 356 ? larguraTela * 0.9 : 320,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                label: 'Crisântemos SST, voltar ao início',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _titulo = 'Início';
                        _revision++;
                      });
                      if (usuario.isAdmin) {
                        unawaited(_atualizarAlertasAdmin());
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/logo.png',
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                            cacheWidth: 144,
                            cacheHeight: 144,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.local_florist,
                              color: AppColors.primary,
                              size: 44,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CRISÂNTEMOS',
                                  style: TextStyle(
                                    color: AppColors.surface,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'TRANSPORTE COLETIVO',
                                  style: TextStyle(
                                    color: AppColors.menuText,
                                    fontSize: 10,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  'SISTEMA DE SST',
                                  style: TextStyle(
                                    color: AppColors.menuText,
                                    fontSize: 10,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Divider(color: Color(0xFF34413A), height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.text,
                      child: Text(
                        _iniciais,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            usuario.nome,
                            style: const TextStyle(
                              color: AppColors.surface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${usuario.isAdmin ? 'Administrador' : 'Colaborador'}${usuario.cargo.isEmpty ? '' : ' · ${usuario.cargo}'}',
                            style: const TextStyle(color: AppColors.menuText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: Color(0xFF34413A), height: 1),
              const SizedBox(height: 10),
              _item(
                destino: destino,
                titulo: 'Início',
                icone: Icons.home_outlined,
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _titulo = 'Início');
                },
              ),
              _item(
                destino: destino,
                titulo: 'EPIs',
                icone: Icons.health_and_safety_outlined,
                onTap: () => _abrir(
                  usuario.isAdmin ? 'Estoque de EPIs' : 'Catálogo de EPIs',
                  EpiScreen(usuario: usuario),
                ),
              ),
              _item(
                destino: destino,
                titulo: 'Treinamentos',
                icone: Icons.school_outlined,
                onTap: () => _abrir(
                  'Treinamentos',
                  TreinamentosScreen(usuario: usuario),
                ),
              ),
              if (!usuario.isAdmin)
                _item(
                  destino: destino,
                  titulo: 'Histórico de treinamentos',
                  icone: Icons.history,
                  onTap: () => _abrir(
                    'Histórico de treinamentos',
                    HistoricoFuncionarioScreen(
                      usuario: usuario,
                      consulta: ConsultaFuncionario.historicoTreinamentos,
                    ),
                  ),
                ),
              if (!usuario.isAdmin)
                _item(
                  destino: destino,
                  titulo: 'Riscos',
                  icone: Icons.shield_outlined,
                  onTap: () => _abrir('Riscos', _telaRiscos()),
                ),
              _item(
                destino: destino,
                titulo: usuario.isAdmin
                    ? 'Entregas de EPI'
                    : 'Minhas entregas de EPI',
                icone: Icons.assignment_turned_in_outlined,
                onTap: () => _abrir(
                  usuario.isAdmin ? 'Entregas de EPI' : 'Minhas entregas',
                  usuario.isAdmin
                      ? EntregasScreen(usuario: usuario)
                      : MinhasEntregasScreen(usuario: usuario),
                ),
              ),
              if (usuario.isAdmin) ...[
                _item(
                  destino: destino,
                  titulo: 'Cadastrar treinamento',
                  icone: Icons.add_circle_outline,
                  onTap: () => _abrir(
                    'Cadastrar treinamento',
                    CadastrarTreinamentoScreen(usuario: usuario),
                  ),
                ),
                _item(
                  destino: destino,
                  titulo: 'Colaboradores',
                  icone: Icons.people_outline,
                  onTap: () => _abrir(
                    'Colaboradores',
                    FuncionarioScreen(usuario: usuario),
                  ),
                ),
              ],
              _item(
                destino: destino,
                titulo: 'Suporte',
                icone: Icons.support_agent_outlined,
                onTap: () => _abrirSuporte(),
              ),
              const Divider(color: Color(0xFF34413A), height: 1),
              const SizedBox(height: 8),
              _item(
                destino: destino,
                titulo: 'Sair',
                icone: Icons.logout,
                onTap: _sair,
                danger: true,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item({
    required String destino,
    required String titulo,
    required IconData icone,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final selecionado =
        destino == titulo ||
        (titulo == 'EPIs' && destino.contains('EPIs')) ||
        (titulo == 'Treinamentos' && destino.contains('Treinamentos')) ||
        (titulo == 'Minhas entregas de EPI' && destino == 'Minhas entregas');
    final color = danger ? const Color(0xFFFFB4A9) : AppColors.menuText;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        selected: selecionado,
        selectedTileColor: AppColors.primary,
        selectedColor: AppColors.text,
        iconColor: selecionado ? AppColors.text : color,
        textColor: selecionado ? AppColors.text : color,
        leading: Icon(icone),
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }
}
