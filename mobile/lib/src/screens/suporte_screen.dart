import 'package:flutter/material.dart';

import '../models/mensagem_suporte.dart';
import '../models/usuario.dart';
import '../services/suporte_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';

class SuporteScreen extends StatefulWidget {
  final Usuario usuario;
  final int? mensagemInicialId;

  const SuporteScreen({
    super.key,
    required this.usuario,
    this.mensagemInicialId,
  });

  @override
  State<SuporteScreen> createState() => _SuporteScreenState();
}

class _SuporteScreenState extends State<SuporteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mensagemController = TextEditingController();
  final _service = SuporteService();
  TipoSuporte _tipo = TipoSuporte.riscos;
  List<MensagemSuporte> _mensagens = [];
  MensagemSuporte? _selecionada;
  int? _confirmarExclusaoId;
  bool _carregando = false;
  bool _enviando = false;
  String? _erro;
  String? _sucesso;

  bool get _isAdmin => widget.usuario.isAdmin;

  @override
  void initState() {
    super.initState();
    if (_isAdmin) _carregarMensagens();
  }

  @override
  void dispose() {
    _mensagemController.dispose();
    super.dispose();
  }

  Future<void> _carregarMensagens() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final mensagens = await _service.listarParaAdmin();
      if (!mounted) return;
      final selecionarId = widget.mensagemInicialId ?? _selecionada?.id;
      setState(() {
        _mensagens = mensagens;
        _selecionada = _encontrarMensagem(selecionarId, mensagens);
        _carregando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _erro = _mensagemErro(error);
        _carregando = false;
      });
    }
  }

  Future<void> _enviar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
      _sucesso = null;
    });
    try {
      await _service.enviar(_tipo, _mensagemController.text);
      if (!mounted) return;
      _mensagemController.clear();
      setState(() {
        _enviando = false;
        _sucesso = 'Mensagem enviada ao administrador.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = _mensagemErro(error);
      });
    }
  }

  Future<void> _marcarVisualizada(MensagemSuporte mensagem) async {
    try {
      final atualizada = await _service.marcarComoVisualizada(mensagem.id);
      if (!mounted) return;
      setState(() {
        _substituir(atualizada);
        _sucesso = 'Mensagem marcada como visualizada.';
        _erro = null;
      });
    } catch (error) {
      if (mounted) setState(() => _erro = _mensagemErro(error));
    }
  }

  Future<void> _excluir(MensagemSuporte mensagem) async {
    if (_confirmarExclusaoId != mensagem.id) {
      setState(() => _confirmarExclusaoId = mensagem.id);
      return;
    }
    try {
      await _service.excluir(mensagem.id);
      if (!mounted) return;
      setState(() {
        _mensagens = _mensagens
            .where((item) => item.id != mensagem.id)
            .toList();
        if (_selecionada?.id == mensagem.id) _selecionada = null;
        _confirmarExclusaoId = null;
        _sucesso = 'Mensagem excluída.';
        _erro = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _confirmarExclusaoId = null;
        _erro = _mensagemErro(error);
      });
    }
  }

  void _substituir(MensagemSuporte atualizada) {
    _mensagens = _mensagens
        .map((item) => item.id == atualizada.id ? atualizada : item)
        .toList();
    if (_selecionada?.id == atualizada.id) _selecionada = atualizada;
  }

  String _mensagemErro(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  MensagemSuporte? _encontrarMensagem(
    int? id,
    Iterable<MensagemSuporte> mensagens,
  ) {
    if (id == null) return null;
    for (final mensagem in mensagens) {
      if (mensagem.id == id) return mensagem;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_isAdmin ? 'Mensagens de suporte' : 'Suporte')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: _isAdmin ? _paginaAdministrador() : _paginaColaborador(),
      ),
    ),
  );

  Widget _paginaColaborador() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const _CabecalhoSuporte(
        rotulo: 'ÁREA DO COLABORADOR',
        titulo: 'Suporte',
        descricao: 'Relate dúvidas ou situações relacionadas a riscos, EPIs, treinamentos ou certificados. Sua mensagem será enviada diretamente ao administrador.',
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.support_agent,
                color: AppColors.warning,
                size: 28,
              ),
              const SizedBox(height: 10),
              Text(
                'Segurança do Trabalho',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Se houver risco imediato, interrompa a atividade e comunique seu gestor ou o responsável pela Segurança do Trabalho.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enviar uma mensagem',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Escolha o assunto e descreva sua dúvida ou reclamação.',
                  style: TextStyle(color: AppColors.muted),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  _FeedbackMensagem(texto: _erro!, erro: true),
                ],
                if (_sucesso != null) ...[
                  const SizedBox(height: 12),
                  _FeedbackMensagem(texto: _sucesso!),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<TipoSuporte>(
                  initialValue: _tipo,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de problema',
                  ),
                  items: TipoSuporte.values
                      .map(
                        (tipo) => DropdownMenuItem(
                          value: tipo,
                          child: Text(tipo.label),
                        ),
                      )
                      .toList(),
                  onChanged: _enviando
                      ? null
                      : (tipo) {
                          if (tipo != null) setState(() => _tipo = tipo);
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mensagemController,
                  minLines: 5,
                  maxLines: 8,
                  maxLength: 4000,
                  enabled: !_enviando,
                  decoration: const InputDecoration(
                    labelText: 'Mensagem',
                    hintText:
                        'Descreva o que aconteceu ou como podemos ajudar.',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Escreva uma mensagem.'
                      : null,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _enviando ? null : _enviar,
                    icon: _enviando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined),
                    label: Text(
                      _enviando ? 'Enviando...' : 'Enviar ao administrador',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Widget _paginaAdministrador() => RefreshIndicator(
    onRefresh: _carregarMensagens,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const _CabecalhoSuporte(
          rotulo: 'ÁREA DO ADMINISTRADOR',
          titulo: 'Mensagens de suporte',
          descricao: 'Consulte os relatos enviados pelos colaboradores, marque-os como visualizados ou exclua as mensagens.',
        ),
        if (_erro != null && _mensagens.isNotEmpty) ...[
          const SizedBox(height: 12),
          _FeedbackMensagem(texto: _erro!, erro: true),
        ],
        if (_sucesso != null) ...[
          const SizedBox(height: 12),
          _FeedbackMensagem(texto: _sucesso!),
        ],
        if (_selecionada case final mensagem?) ...[
          const SizedBox(height: 12),
          _detalheMensagem(mensagem),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Caixa de entrada',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Atualizar mensagens',
              onPressed: _carregando ? null : _carregarMensagens,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (_carregando)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_mensagens.isEmpty && _erro != null)
          AppErrorState(message: _erro!, onRetry: _carregarMensagens)
        else if (_mensagens.isEmpty)
          const AppEmptyState(
            title: 'Nenhuma mensagem de suporte',
            message:
                'As mensagens enviadas pelos colaboradores aparecerão aqui.',
            icon: Icons.mark_email_read_outlined,
          )
        else
          ..._mensagens.map(_cartaoMensagem),
      ],
    ),
  );

  Widget _cartaoMensagem(MensagemSuporte mensagem) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => setState(() {
        _selecionada = mensagem;
        _confirmarExclusaoId = null;
        _sucesso = null;
      }),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              mensagem.visualizada
                  ? Icons.mark_email_read_outlined
                  : Icons.mark_email_unread_outlined,
              color: mensagem.visualizada ? AppColors.muted : AppColors.warning,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${mensagem.tipo.label} · ${mensagem.nomeUsuario}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mensagem.mensagem,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _data(mensagem.criadaEm),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (!mensagem.visualizada) ...[
              const SizedBox(width: 8),
              const CircleAvatar(radius: 4, backgroundColor: AppColors.error),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _detalheMensagem(MensagemSuporte mensagem) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Relato sobre ${mensagem.tipo.label}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              _StatusMensagem(visualizada: mensagem.visualizada),
            ],
          ),
          const SizedBox(height: 16),
          _DadoMensagem(rotulo: 'Colaborador', valor: mensagem.nomeUsuario),
          _DadoMensagem(rotulo: 'E-mail', valor: mensagem.emailUsuario),
          _DadoMensagem(rotulo: 'Enviada em', valor: _data(mensagem.criadaEm)),
          const SizedBox(height: 10),
          const Text('Mensagem', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              mensagem.mensagem,
              style: const TextStyle(height: 1.45),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (!mensagem.visualizada)
                FilledButton.tonalIcon(
                  onPressed: () => _marcarVisualizada(mensagem),
                  icon: const Icon(Icons.done),
                  label: const Text('Marcar como visualizada'),
                ),
              if (_confirmarExclusaoId == mensagem.id) ...[
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('Excluir esta mensagem?'),
                ),
                FilledButton(
                  onPressed: () => _excluir(mensagem),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.surface,
                  ),
                  child: const Text('Confirmar exclusão'),
                ),
                TextButton(
                  onPressed: () => setState(() => _confirmarExclusaoId = null),
                  child: const Text('Cancelar'),
                ),
              ] else
                TextButton.icon(
                  onPressed: () => _excluir(mensagem),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Excluir mensagem'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  String _data(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}

class _CabecalhoSuporte extends StatelessWidget {
  final String rotulo;
  final String titulo;
  final String descricao;

  const _CabecalhoSuporte({
    required this.rotulo,
    required this.titulo,
    required this.descricao,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        rotulo,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.warning,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 7),
      Text(
        titulo,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      Text(
        descricao,
        style: const TextStyle(color: AppColors.muted, height: 1.45),
      ),
    ],
  );
}

class _DadoMensagem extends StatelessWidget {
  final String rotulo;
  final String valor;

  const _DadoMensagem({required this.rotulo, required this.valor});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Wrap(
      spacing: 6,
      children: [
        Text('$rotulo:', style: const TextStyle(color: AppColors.muted)),
        Text(valor, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

class _StatusMensagem extends StatelessWidget {
  final bool visualizada;

  const _StatusMensagem({required this.visualizada});

  @override
  Widget build(BuildContext context) {
    final color = visualizada ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        visualizada ? 'Visualizada' : 'Não visualizada',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _FeedbackMensagem extends StatelessWidget {
  final String texto;
  final bool erro;

  const _FeedbackMensagem({required this.texto, this.erro = false});

  @override
  Widget build(BuildContext context) {
    final color = erro ? AppColors.error : AppColors.success;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(texto, style: TextStyle(color: color, fontSize: 14)),
    );
  }
}
