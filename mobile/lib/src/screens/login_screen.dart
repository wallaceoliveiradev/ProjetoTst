import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  bool _carregando = false;
  bool _ocultarSenha = true;
  String? _erro;

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _fazerLogin() async {
    if (_formKey.currentState?.validate() != true) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _erro = null;
      _carregando = true;
    });
    try {
      final Usuario usuario = await AuthService().login(
        _emailController.text,
        _senhaController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => MainScreen(usuario: usuario)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _erro = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _recuperarAcesso() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Recuperar acesso'),
      content: const Text(
        'Para redefinir sua senha, solicite ajuda ao administrador do sistema.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );

  InputDecoration _decoracaoCampo(String dica) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return InputDecoration(
      hintText: dica,
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: Color(0xFFC62828)),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: Color(0xFFC62828), width: 2),
      ),
    );
  }

  Widget _rotuloCampo(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      texto,
      style: TextStyle(
        color: Colors.white.withAlpha(230),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: Image.asset(
            'assets/fundo-onibus.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.menu),
          ),
        ),
        ColoredBox(color: AppColors.menu.withAlpha(153)),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 600;
              final horizontalPadding = isMobile ? 16.0 : 24.0;
              final verticalPadding = isMobile ? 16.0 : 24.0;
              final minHeight = constraints.maxHeight > verticalPadding * 2
                  ? constraints.maxHeight - verticalPadding * 2
                  : 0.0;

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: verticalPadding,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: minHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x8C000000),
                              blurRadius: 70,
                              offset: Offset(0, 25),
                            ),
                            BoxShadow(
                              color: Color(0x1FFFFFFF),
                              blurRadius: 0,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xE0232323),
                                    Color(0xC70F0F0F),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withAlpha(46),
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(isMobile ? 24 : 32),
                                child: AutofillGroup(
                                  child: Form(
                                    key: _formKey,
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Center(
                                          child: Image.asset(
                                            'assets/logo.png',
                                            width: 96,
                                            height: 96,
                                            fit: BoxFit.contain,
                                            semanticLabel: 'Logo Crisântemos',
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        Text(
                                          'Acesse sua conta',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall
                                              ?.copyWith(
                                                color: Colors.white,
                                                fontSize: 28,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Digite seu e-mail e senha para acessar a plataforma',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: Colors.white.withAlpha(
                                                  184,
                                                ),
                                              ),
                                        ),
                                        const SizedBox(height: 24),
                                        _rotuloCampo('E-mail'),
                                        TextFormField(
                                          controller: _emailController,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          autofillHints: const [
                                            AutofillHints.username,
                                            AutofillHints.email,
                                          ],
                                          autocorrect: false,
                                          style: const TextStyle(
                                            color: AppColors.text,
                                          ),
                                          decoration: _decoracaoCampo(
                                            'Digite seu e-mail',
                                          ),
                                          validator: (value) {
                                            final email = value?.trim() ?? '';
                                            if (email.isEmpty) {
                                              return 'Informe seu e-mail.';
                                            }
                                            if (!RegExp(
                                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                            ).hasMatch(email)) {
                                              return 'Informe um e-mail válido.';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 20),
                                        _rotuloCampo('Senha'),
                                        TextFormField(
                                          controller: _senhaController,
                                          obscureText: _ocultarSenha,
                                          textInputAction: TextInputAction.done,
                                          autofillHints: const [
                                            AutofillHints.password,
                                          ],
                                          onFieldSubmitted: (_) {
                                            if (!_carregando) _fazerLogin();
                                          },
                                          style: const TextStyle(
                                            color: AppColors.text,
                                          ),
                                          decoration:
                                              _decoracaoCampo(
                                                'Digite sua senha',
                                              ).copyWith(
                                                suffixIcon: IconButton(
                                                  onPressed: () => setState(
                                                    () => _ocultarSenha =
                                                        !_ocultarSenha,
                                                  ),
                                                  icon: Icon(
                                                    _ocultarSenha
                                                        ? Icons
                                                              .visibility_outlined
                                                        : Icons
                                                              .visibility_off_outlined,
                                                  ),
                                                  tooltip: _ocultarSenha
                                                      ? 'Mostrar senha'
                                                      : 'Ocultar senha',
                                                ),
                                              ),
                                          validator: (value) =>
                                              value == null || value.isEmpty
                                              ? 'Informe sua senha.'
                                              : null,
                                        ),
                                        if (_erro != null) ...[
                                          const SizedBox(height: 12),
                                          Semantics(
                                            liveRegion: true,
                                            child: Text(
                                              _erro!,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Color(0xFFC62828),
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 20),
                                        FilledButton(
                                          onPressed: _carregando
                                              ? null
                                              : _fazerLogin,
                                          style: FilledButton.styleFrom(
                                            foregroundColor: AppColors.text,
                                            backgroundColor: AppColors.primary,
                                            minimumSize: const Size.fromHeight(
                                              44,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 10,
                                            ),
                                            side: const BorderSide(
                                              color: Color(0xFFB58A0D),
                                            ),
                                            textStyle: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          child: _carregando
                                              ? const SizedBox.square(
                                                  dimension: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: AppColors.text,
                                                      ),
                                                )
                                              : const Text('Entrar'),
                                        ),
                                        const SizedBox(height: 16),
                                        OutlinedButton(
                                          onPressed: _carregando
                                              ? null
                                              : _recuperarAcesso,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.text,
                                            backgroundColor: AppColors.surface,
                                            minimumSize: const Size.fromHeight(
                                              44,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 10,
                                            ),
                                            side: const BorderSide(
                                              color: AppColors.border,
                                            ),
                                            textStyle: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          child: const Text(
                                            'Precisa redefinir sua senha?',
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        Text(
                                          'Ao continuar, você concorda com os Termos de Serviço e Política de Privacidade.',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Colors.white.withAlpha(
                                                  184,
                                                ),
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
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
