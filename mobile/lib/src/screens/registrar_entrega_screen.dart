import 'package:flutter/material.dart';

import '../models/epi.dart';
import '../models/funcionario.dart';
import '../services/entrega_epi_service.dart';
import '../services/epi_service.dart';
import '../services/funcionario_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';

class RegistrarEntregaScreen extends StatefulWidget {
  final int? funcionarioId;
  final String? nomeEpi;
  final int? quantidade;
  final String? motivo;

  const RegistrarEntregaScreen({
    super.key,
    this.funcionarioId,
    this.nomeEpi,
    this.quantidade,
    this.motivo,
  });

  @override
  State<RegistrarEntregaScreen> createState() => _RegistrarEntregaScreenState();
}

class _RegistrarEntregaScreenState extends State<RegistrarEntregaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantidade = TextEditingController(text: '1');
  final _observacoes = TextEditingController();
  late Future<void> _carregamento;
  List<Funcionario> _colaboradores = [];
  List<Epi> _estoque = [];
  int? _funcionarioId;
  String? _nomeEpi;
  DateTime _dataEntrega = DateTime.now();
  bool _salvando = false;

  Map<String, int> get _disponiveis {
    final result = <String, int>{};
    for (final epi in _estoque) {
      if (epi.validade != null && epi.vencido) continue;
      result.update(
        epi.nome,
        (quantity) => quantity + (epi.quantidade ?? 0),
        ifAbsent: () => epi.quantidade ?? 0,
      );
    }
    return result..removeWhere((_, quantity) => quantity <= 0);
  }

  @override
  void initState() {
    super.initState();
    _funcionarioId = widget.funcionarioId;
    _nomeEpi = widget.nomeEpi;
    if (widget.quantidade != null) _quantidade.text = '${widget.quantidade}';
    _observacoes.text = widget.motivo ?? '';
    _carregamento = _carregar();
  }

  @override
  void dispose() {
    _quantidade.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final result = await Future.wait<Object>([
      FuncionarioService().buscarColaboradoresAtivos(),
      EpiService().buscarEpis(administrador: true),
    ]);
    _colaboradores = result[0] as List<Funcionario>;
    _estoque = result[1] as List<Epi>;
    if (_colaboradores.isNotEmpty &&
        !_colaboradores.any((user) => user.id == _funcionarioId)) {
      _funcionarioId = _colaboradores.first.id;
    }
    final names = _disponiveis.keys;
    if (names.isNotEmpty && !names.any((name) => name == _nomeEpi)) {
      _nomeEpi = names.first;
    }
  }

  Future<void> _recarregar() async {
    final future = _carregar();
    setState(() => _carregamento = future);
    try {
      await future;
    } catch (_) {
      // A falha é mostrada pelo FutureBuilder.
    }
  }

  Future<void> _escolherData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataEntrega,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (data != null && mounted) setState(() => _dataEntrega = data);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_funcionarioId == null || _nomeEpi == null) return;

    setState(() => _salvando = true);
    try {
      await EntregaEpiService().registrar(
        funcionarioId: _funcionarioId!,
        nomeEpi: _nomeEpi!,
        quantidade: int.parse(_quantidade.text.trim()),
        dataEntrega: _dataEntrega,
        observacoes: _observacoes.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entrega registrada e estoque atualizado.'),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Registrar entrega de EPI')),
    body: FutureBuilder<void>(
      future: _carregamento,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AppErrorState.fromError(snapshot.error!, onRetry: _recarregar);
        }
        final disponiveis = _disponiveis;
        if (_colaboradores.isEmpty || disponiveis.isEmpty) {
          return AppEmptyState(
            title: 'Não é possível registrar a entrega',
            message: _colaboradores.isEmpty
                ? 'Cadastre um colaborador ativo antes de registrar uma entrega.'
                : 'Não há EPIs válidos disponíveis no estoque.',
            icon: Icons.assignment_late_outlined,
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: _funcionarioId,
                    decoration: const InputDecoration(
                      labelText: 'Colaborador',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final user in _colaboradores)
                        DropdownMenuItem(
                          value: user.id,
                          child: Text('${user.nome} · ${user.cargo}'),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _funcionarioId = value),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _nomeEpi,
                    decoration: const InputDecoration(
                      labelText: 'EPI',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final item in disponiveis.entries)
                        DropdownMenuItem(
                          value: item.key,
                          child: Text(
                            '${item.key} · ${item.value} disponíveis',
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _nomeEpi = value),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _quantidade,
                    decoration: const InputDecoration(
                      labelText: 'Quantidade',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final quantity = int.tryParse(value?.trim() ?? '');
                      if (quantity == null || quantity < 1) {
                        return 'Informe uma quantidade maior que zero.';
                      }
                      if (_nomeEpi != null &&
                          quantity > (disponiveis[_nomeEpi] ?? 0)) {
                        return 'Estoque disponível: ${disponiveis[_nomeEpi]}.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _escolherData,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      'Data da entrega: ${_formatarData(_dataEntrega)}',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _observacoes,
                    maxLength: 1000,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Observações',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _salvando ? null : _salvar,
                      icon: _salvando
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        _salvando ? 'Salvando...' : 'Registrar entrega',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  String _formatarData(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
}
