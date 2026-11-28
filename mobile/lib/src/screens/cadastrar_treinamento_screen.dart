import 'package:flutter/material.dart';

import '../models/funcionario.dart';
import '../models/usuario.dart';
import '../services/funcionario_service.dart';
import '../services/treinamento_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';

class CadastrarTreinamentoScreen extends StatefulWidget {
  final Usuario usuario;

  const CadastrarTreinamentoScreen({super.key, required this.usuario});

  @override
  State<CadastrarTreinamentoScreen> createState() =>
      _CadastrarTreinamentoScreenState();
}

class _CadastrarTreinamentoScreenState
    extends State<CadastrarTreinamentoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _norma = TextEditingController();
  final _descricao = TextEditingController();
  final _cargaHoraria = TextEditingController();
  final _validade = TextEditingController();
  final Set<int> _usuariosSelecionados = {};
  late Future<List<Funcionario>> _colaboradores;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _colaboradores = FuncionarioService().buscarColaboradoresAtivos();
  }

  Future<void> _atualizarColaboradores() async {
    final future = FuncionarioService().buscarColaboradoresAtivos();
    setState(() => _colaboradores = future);
    try {
      await future;
    } catch (_) {
      // A falha é exibida dentro da lista de colaboradores.
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _norma.dispose();
    _descricao.dispose();
    _cargaHoraria.dispose();
    _validade.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_usuariosSelecionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione ao menos um colaborador.')),
      );
      return;
    }
    setState(() => _salvando = true);
    try {
      await TreinamentoService().cadastrar(
        nome: _nome.text.trim(),
        norma: _norma.text.trim(),
        descricao: _descricao.text.trim(),
        cargaHoraria: int.parse(_cargaHoraria.text.trim()),
        validadeMeses: int.parse(_validade.text.trim()),
        participantes: _usuariosSelecionados.length,
        usuarioIds: _usuariosSelecionados.toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Treinamento cadastrado e associado aos colaboradores selecionados.',
          ),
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

  String? _validarInteiro(String? value, {required bool permitirZero}) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || (permitirZero ? number < 0 : number <= 0)) {
      return permitirZero
          ? 'Informe zero ou um número inteiro positivo.'
          : 'Informe um número inteiro maior que zero.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.usuario.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acesso restrito')),
        body: const AppErrorState(
          message: 'Apenas administradores podem cadastrar treinamentos.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar treinamento')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _campo(_nome, 'Nome do treinamento', required: true),
                const SizedBox(height: 14),
                _campo(_norma, 'Norma (ex.: NR-35)', required: true),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descricao,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    border: OutlineInputBorder(),
                  ),
                  minLines: 2,
                  maxLines: 4,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Informe a descrição.'
                      : null,
                ),
                const SizedBox(height: 14),
                _campo(
                  _cargaHoraria,
                  'Carga horária (horas)',
                  number: true,
                  validator: (value) =>
                      _validarInteiro(value, permitirZero: false),
                ),
                const SizedBox(height: 14),
                _campo(
                  _validade,
                  'Validade (meses)',
                  number: true,
                  validator: (value) =>
                      _validarInteiro(value, permitirZero: false),
                ),
                const SizedBox(height: 18),
                Text(
                  'Associar colaboradores',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Somente os colaboradores selecionados verão este treinamento no aplicativo.',
                ),
                FutureBuilder<List<Funcionario>>(
                  future: _colaboradores,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return AppErrorState.fromError(
                        snapshot.error!,
                        onRetry: _atualizarColaboradores,
                      );
                    }
                    final users = snapshot.data ?? [];
                    if (users.isEmpty) {
                      return const AppEmptyState(
                        title: 'Nenhum colaborador ativo cadastrado',
                        icon: Icons.people_outline,
                      );
                    }
                    return Column(
                      children: [
                        for (final user in users)
                          CheckboxListTile(
                            value: _usuariosSelecionados.contains(user.id),
                            title: Text(user.nome),
                            subtitle: Text('${user.cargo} · ${user.email}'),
                            onChanged: (selected) => setState(() {
                              if (selected == true) {
                                _usuariosSelecionados.add(user.id);
                              } else {
                                _usuariosSelecionados.remove(user.id);
                              }
                            }),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _salvando ? null : _cadastrar,
                    icon: _salvando
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      _salvando ? 'Salvando...' : 'Cadastrar treinamento',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campo(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool number = false,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: number ? TextInputType.number : TextInputType.text,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator:
        validator ??
        (required
            ? (value) => value == null || value.trim().isEmpty
                  ? 'Informe $label.'
                  : null
            : null),
  );
}
