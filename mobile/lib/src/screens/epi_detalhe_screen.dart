import 'package:flutter/material.dart';

import '../models/entrega_epi.dart';
import '../models/epi.dart';
import '../models/usuario.dart';
import '../services/entrega_epi_service.dart';
import '../services/solicitacao_epi_service.dart';
import '../theme/app_theme.dart';

class EpiDetalheScreen extends StatefulWidget {
  final Epi epi;
  final Usuario usuario;

  const EpiDetalheScreen({super.key, required this.epi, required this.usuario});

  @override
  State<EpiDetalheScreen> createState() => _EpiDetalheScreenState();
}

class _EpiDetalheScreenState extends State<EpiDetalheScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantidade = TextEditingController(text: '1');
  final _motivo = TextEditingController();
  late Future<int> _quantidadePossuida;
  bool? _devolucao;
  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _quantidadePossuida = _buscarQuantidadePossuida();
  }

  @override
  void dispose() {
    _quantidade.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<int> _buscarQuantidadePossuida() async {
    final entregas = await EntregaEpiService().buscarMinhas();
    return entregas.fold<int>(0, (total, entrega) {
      final itens = entrega.itens.isNotEmpty
          ? entrega.itens
          : entrega.epi.isEmpty
          ? const <EntregaEpiItem>[]
          : [EntregaEpiItem(nome: entrega.epi, quantidade: entrega.quantidade)];
      return total +
          itens
              .where(
                (item) =>
                    item.nome.toLowerCase() == widget.epi.nome.toLowerCase(),
              )
              .fold<int>(0, (sum, item) => sum + item.quantidade);
    });
  }

  void _selecionarAcao(bool devolucao, int? disponivel) {
    setState(() {
      _erro = null;
      _devolucao = devolucao;
      _quantidade.text = '1';
      _motivo.clear();
      if (devolucao && disponivel == 0) _erro = 'Indisponível';
    });
  }

  Future<void> _enviar(int disponivel) async {
    if (!_formKey.currentState!.validate()) return;
    final devolucao = _devolucao == true;
    final quantidade = int.parse(_quantidade.text.trim());
    if (devolucao && disponivel == 0) {
      setState(() => _erro = 'Indisponível');
      return;
    }
    if (devolucao && quantidade > disponivel) {
      setState(() => _erro = 'Quantidade Indisponível');
      return;
    }

    setState(() {
      _erro = null;
      _enviando = true;
    });
    try {
      await SolicitacaoEpiService().enviar(
        devolucao: devolucao,
        epi: widget.epi.nome,
        quantidade: quantidade,
        motivo: _motivo.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            devolucao
                ? 'Pedido de devolução enviado ao administrador.'
                : 'Solicitação enviada ao administrador.',
          ),
        ),
      );
      setState(() {
        _devolucao = null;
        _motivo.clear();
        _quantidade.text = '1';
      });
    } catch (error) {
      if (!mounted) return;
      final mensagem = error.toString().replaceFirst('Exception: ', '');
      setState(() => _erro = mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = widget.usuario.isAdmin;
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do EPI')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.health_and_safety,
                  size: 88,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.epi.nome,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                widget.epi.categoria,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Divider(height: 32),
              _linha(
                Icons.verified_outlined,
                'Certificado de Aprovação (CA)',
                widget.epi.ca,
              ),
              if (admin) ...[
                _linha(
                  Icons.inventory_2_outlined,
                  'Quantidade em estoque',
                  '${widget.epi.quantidade ?? 0} un.',
                ),
                _linha(
                  Icons.event_outlined,
                  'Validade do lote',
                  widget.epi.validadeFormatada,
                  cor: widget.epi.vencido ? AppColors.error : null,
                ),
                if (widget.epi.dataEntrada != null)
                  _linha(
                    Icons.input_outlined,
                    'Data de entrada',
                    _data(widget.epi.dataEntrada!),
                  ),
              ] else ...[
                const SizedBox(height: 12),
                FutureBuilder<int>(
                  future: _quantidadePossuida,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Não foi possível verificar seus EPIs recebidos para devolução.',
                            style: TextStyle(color: AppColors.error),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => _selecionarAcao(false, 0),
                            icon: const Icon(Icons.add_shopping_cart_outlined),
                            label: const Text('Solicitar EPI'),
                          ),
                          if (_devolucao == false) ...[
                            const SizedBox(height: 18),
                            _formulario(0),
                          ],
                        ],
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final possuida = snapshot.requireData;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Quantidade relacionada a você: $possuida'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _selecionarAcao(false, possuida),
                          icon: const Icon(Icons.add_shopping_cart_outlined),
                          label: const Text('Solicitar EPI'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => _selecionarAcao(true, possuida),
                          icon: const Icon(Icons.assignment_return_outlined),
                          label: const Text('Devolver EPI'),
                        ),
                        if (_devolucao != null) ...[
                          const SizedBox(height: 18),
                          _formulario(possuida),
                        ],
                      ],
                    );
                  },
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Os dados exibidos vêm do cadastro de EPIs do sistema TST.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formulario(int disponivel) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _devolucao! ? 'Solicitar devolução' : 'Solicitar entrega',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            if (_devolucao!) ...[
              const SizedBox(height: 4),
              Text('Você tem $disponivel unidade(s) deste EPI.'),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantidade,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantidade',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final quantidade = int.tryParse(value?.trim() ?? '');
                if (quantidade == null || quantidade < 1) {
                  return 'Informe uma quantidade válida.';
                }
                if (_devolucao! && quantidade > disponivel) {
                  return 'Quantidade Indisponível';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _motivo,
              minLines: 3,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: _devolucao!
                    ? 'Motivo da devolução'
                    : 'Motivo da solicitação',
                border: const OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Escreva o motivo.' : null,
            ),
            if (_erro != null) ...[
              const SizedBox(height: 4),
              Text(
                _erro!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _enviando ? null : () => _enviar(disponivel),
              child: _enviando
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _devolucao!
                          ? 'Enviar pedido de devolução'
                          : 'Enviar solicitação',
                    ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _linha(IconData icon, String titulo, String valor, {Color? cor}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: cor ?? AppColors.success),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(color: cor ?? AppColors.text),
                  children: [
                    TextSpan(
                      text: '$titulo: ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: valor),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  String _data(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}
