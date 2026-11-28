import 'package:flutter/material.dart';

import '../models/risco_usuario.dart';
import '../models/usuario.dart';
import '../screens/riscos_screen.dart';
import '../services/risco_service.dart';
import '../theme/app_theme.dart';

class RiscosDashboardCard extends StatefulWidget {
  final Usuario usuario;
  final VoidCallback? onTap;

  const RiscosDashboardCard({super.key, required this.usuario, this.onTap});

  @override
  State<RiscosDashboardCard> createState() => _RiscosDashboardCardState();
}

class _RiscosDashboardCardState extends State<RiscosDashboardCard> {
  late Future<List<RiscoUsuario>> _riscos;

  @override
  void initState() {
    super.initState();
    _riscos = RiscoService().buscarMinhasAssociacoes();
  }

  Future<void> _abrir() async {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RiscosScreen(usuario: widget.usuario),
      ),
    );
    if (mounted) {
      setState(() => _riscos = RiscoService().buscarMinhasAssociacoes());
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: _abrir,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<RiscoUsuario>>(
          future: _riscos,
          builder: (context, snapshot) {
            final risks = snapshot.data;
            final highest = risks == null
                ? NivelRisco.desconhecido
                : RiscoUsuario.maisAlto(risks);
            final color = _corNivel(highest);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withAlpha(24),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.warning,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Riscos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    risks == null)
                  const Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Text('Carregando riscos...'),
                    ],
                  )
                else if (snapshot.hasError && risks == null)
                  const Text(
                    'Não foi possível consultar seus riscos. Toque para abrir e tentar novamente.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${risks?.length ?? 0}',
                        style: const TextStyle(
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            risks?.length == 1
                                ? 'risco relacionado'
                                : 'riscos relacionados',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Nível mais alto registrado',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      _NivelBadge(nivel: highest, color: color),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );

  Color _corNivel(NivelRisco nivel) => switch (nivel) {
    NivelRisco.baixo => AppColors.success,
    NivelRisco.medio => AppColors.warning,
    NivelRisco.alto => AppColors.error,
    NivelRisco.desconhecido => AppColors.muted,
  };
}

class _NivelBadge extends StatelessWidget {
  final NivelRisco nivel;
  final Color color;

  const _NivelBadge({required this.nivel, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withAlpha(22),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withAlpha(80)),
    ),
    child: Text(
      nivel.label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}
