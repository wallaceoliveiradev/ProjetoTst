import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/funcionario.dart';
import '../models/treinamento.dart';
import '../models/treinamento_realizado.dart';
import '../models/usuario.dart';
import '../services/funcionario_service.dart';
import '../services/treinamento_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_error_state.dart';
import '../widgets/status_badge.dart';

class TreinamentosScreen extends StatefulWidget {
  final Usuario usuario;
  final bool apenasPendentes;

  const TreinamentosScreen({
    super.key,
    required this.usuario,
    this.apenasPendentes = false,
  });

  @override
  State<TreinamentosScreen> createState() => _TreinamentosScreenState();
}

class _TreinamentosScreenState extends State<TreinamentosScreen> {
  late Future<void> _carregamento;
  List<Treinamento> _treinamentos = [];
  List<TreinamentoRealizado> _historico = [];

  Map<int, TreinamentoRealizado> get _ultimosRegistros {
    final result = <int, TreinamentoRealizado>{};
    for (final record in _historico) {
      final previous = result[record.treinamento.id];
      if (previous == null ||
          record.dataConclusao.isAfter(previous.dataConclusao) ||
          (record.dataConclusao.isAtSameMomentAs(previous.dataConclusao) &&
              record.id > previous.id)) {
        result[record.treinamento.id] = record;
      }
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _carregamento = _carregar();
  }

  Future<void> _carregar() async {
    final service = TreinamentoService();
    final results = await Future.wait<Object>([
      service.buscarTreinamentos(),
      service.buscarHistorico(),
    ]);
    _treinamentos = results[0] as List<Treinamento>;
    _historico = results[1] as List<TreinamentoRealizado>;
  }

  Future<void> _atualizar() async {
    final future = _carregar();
    setState(() => _carregamento = future);
    try {
      await future;
    } catch (_) {
      // O FutureBuilder apresenta a falha.
    }
  }

  bool _estaConcluido(TreinamentoRealizado? record) =>
      record != null &&
      const {'VALIDO', 'ALERTA'}.contains(record.status.toUpperCase());

  Future<void> _registrarConclusao(Treinamento treinamento) async {
    final salvo = await showDialog<bool>(
      context: context,
      builder: (_) => _RegistroConclusaoDialog(treinamento: treinamento),
    );
    if (salvo == true && mounted) await _atualizar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.apenasPendentes ? 'Treinamentos pendentes' : 'Treinamentos',
      ),
    ),
    body: FutureBuilder<void>(
      future: _carregamento,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AppErrorState.fromError(snapshot.error!, onRetry: _atualizar);
        }

        final last = _ultimosRegistros;
        final pending = _treinamentos
            .where((training) => !_estaConcluido(last[training.id]))
            .toList();
        final items = widget.apenasPendentes ? pending : _treinamentos;
        final completedCount = _treinamentos.length - pending.length;

        return RefreshIndicator(
          onRefresh: _atualizar,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.usuario.isAdmin
                                ? '${_treinamentos.length} treinamentos cadastrados'
                                : '$completedCount de ${_treinamentos.length} treinamentos válidos',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (!widget.usuario.isAdmin) ...[
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                              value: _treinamentos.isEmpty
                                  ? 0
                                  : completedCount / _treinamentos.length,
                              minHeight: 8,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (items.isEmpty)
                    const AppEmptyState(
                      title: 'Nenhum treinamento encontrado',
                      icon: Icons.school_outlined,
                    ),
                  for (final training in items)
                    _TreinamentoCard(
                      treinamento: training,
                      registro: widget.usuario.isAdmin
                          ? null
                          : last[training.id],
                      administrador: widget.usuario.isAdmin,
                      concluido:
                          !widget.usuario.isAdmin &&
                          _estaConcluido(last[training.id]),
                      onRegistrar: () => _registrarConclusao(training),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _TreinamentoCard extends StatelessWidget {
  final Treinamento treinamento;
  final TreinamentoRealizado? registro;
  final bool administrador;
  final bool concluido;
  final VoidCallback onRegistrar;

  const _TreinamentoCard({
    required this.treinamento,
    required this.registro,
    required this.administrador,
    required this.concluido,
    required this.onRegistrar,
  });

  @override
  Widget build(BuildContext context) {
    final status = registro?.status.toUpperCase();
    final vencido = status == 'VENCIDO' || (registro?.estaVencido ?? false);
    final invalidado = status == 'INVALIDADO';
    final color = concluido
        ? AppColors.success
        : (vencido || invalidado ? AppColors.error : AppColors.warning);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  concluido ? Icons.check_circle : Icons.school,
                  color: color,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    treinamento.titulo,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${treinamento.norma} · ${treinamento.cargaHoraria} h · Validade ${treinamento.validadeMeses} meses',
            ),
            if (treinamento.descricao.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(treinamento.descricao),
            ],
            const SizedBox(height: 10),
            if (administrador)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(status: treinamento.status),
                  Text('${treinamento.participantes} participante(s)'),
                ],
              )
            else if (concluido)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    status: status ?? 'VALIDO',
                    label: status == 'ALERTA' ? 'Vence em breve' : 'Válido',
                  ),
                  Text('até ${registro!.dataVencimentoFormatada}'),
                ],
              )
            else if (registro != null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    status: invalidado ? 'INVALIDADO' : 'VENCIDO',
                    label: invalidado ? 'Certificado invalidado' : 'Vencido',
                  ),
                  Text('conclusão ${registro!.dataFormatada}'),
                ],
              )
            else
              const StatusBadge(
                status: 'PENDENTE',
                label: 'Sem conclusão registrada',
              ),
            if (administrador)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRegistrar,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Registrar certificado'),
                ),
              )
            else if (!concluido)
              const Text(
                'Solicite ao responsável o registro da conclusão com o certificado.',
              ),
          ],
        ),
      ),
    );
  }
}

class _RegistroConclusaoDialog extends StatefulWidget {
  final Treinamento treinamento;

  const _RegistroConclusaoDialog({required this.treinamento});

  @override
  State<_RegistroConclusaoDialog> createState() =>
      _RegistroConclusaoDialogState();
}

class _RegistroConclusaoDialogState extends State<_RegistroConclusaoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _instrutor = TextEditingController();
  final _conteudo = TextEditingController();
  late Future<List<Funcionario>> _colaboradores;
  int? _usuarioId;
  DateTime _data = DateTime.now();
  PlatformFile? _certificado;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _colaboradores = FuncionarioService().buscarColaboradoresAtivos();
  }

  @override
  void dispose() {
    _instrutor.dispose();
    _conteudo.dispose();
    super.dispose();
  }

  Future<void> _selecionarCertificado() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'png',
        'jpg',
        'jpeg',
        'gif',
        'bmp',
        'webp',
      ],
    );
    if (file != null && mounted) setState(() => _certificado = file);
  }

  Future<void> _selecionarData() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) setState(() => _data = selected);
  }

  Future<void> _salvar() async {
    if (_usuarioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não há colaborador ativo para selecionar.'),
        ),
      );
      return;
    }
    if (_formKey.currentState?.validate() != true) return;
    if (_certificado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anexe o certificado da conclusão.')),
      );
      return;
    }
    final certificate = _certificado!;
    final size = certificate.lengthSync() ?? await certificate.length();
    if (!mounted) return;
    if (size == null || size == 0 || size > 10 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O certificado deve ter até 10 MB.')),
      );
      return;
    }

    setState(() => _salvando = true);
    try {
      await TreinamentoService().registrarConclusao(
        treinamentoId: widget.treinamento.id,
        usuarioId: _usuarioId!,
        dataConclusao: _data,
        cargaHoraria: widget.treinamento.cargaHoraria,
        instrutor: _instrutor.text,
        conteudoProgramatico: _conteudo.text,
        nomeArquivo: certificate.name,
        bytesCertificado: await certificate.readAsBytes(),
      );
      if (!mounted) return;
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
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Registrar conclusão · ${widget.treinamento.titulo}'),
    content: SizedBox(
      width: 480,
      child: FutureBuilder<List<Funcionario>>(
        future: _colaboradores,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return AppErrorState.fromError(snapshot.error!);
          }
          final collaborators = snapshot.data ?? [];
          if (collaborators.isEmpty) {
            return const Text('Não há colaboradores ativos para selecionar.');
          }
          _usuarioId ??= collaborators.first.id;
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: _usuarioId,
                    decoration: const InputDecoration(labelText: 'Colaborador'),
                    items: [
                      for (final user in collaborators)
                        DropdownMenuItem(
                          value: user.id,
                          child: Text(user.nome),
                        ),
                    ],
                    onChanged: (value) => setState(() => _usuarioId = value),
                  ),
                  TextFormField(
                    controller: _instrutor,
                    decoration: const InputDecoration(labelText: 'Instrutor'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe o instrutor.'
                        : null,
                  ),
                  TextFormField(
                    controller: _conteudo,
                    decoration: const InputDecoration(
                      labelText: 'Conteúdo programático',
                    ),
                    minLines: 2,
                    maxLines: 4,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe o conteúdo programático.'
                        : null,
                  ),
                  TextButton.icon(
                    onPressed: _selecionarData,
                    icon: const Icon(Icons.calendar_today),
                    label: Text('Conclusão: ${_formatar(_data)}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _selecionarCertificado,
                    icon: const Icon(Icons.attach_file),
                    label: Text(
                      _certificado?.name ??
                          'Anexar certificado (PDF ou imagem)',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: _salvando ? null : () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _salvando ? null : _salvar,
        child: _salvando
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Salvar'),
      ),
    ],
  );

  String _formatar(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}
