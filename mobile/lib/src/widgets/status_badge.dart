import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;

  const StatusBadge({super.key, required this.status, this.label});

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toUpperCase();
    final (color, icon) = switch (normalized) {
      'VALIDO' ||
      'VÁLIDO' ||
      'ATIVO' ||
      'BAIXO' ||
      'CONCLUIDO' ||
      'CONCLUÍDO' ||
      'APROVADO' => (AppColors.success, Icons.check_circle_outline),
      'ALERTA' ||
      'MEDIO' ||
      'PENDENTE' ||
      'AGUARDANDO' => (AppColors.warning, Icons.warning_amber_rounded),
      'VENCIDO' ||
      'ALTO' ||
      'EXPIRADO' ||
      'INVALIDADO' ||
      'INATIVO' ||
      'BLOQUEADO' ||
      'CANCELADO' ||
      'ERRO' => (AppColors.error, Icons.error_outline),
      _ => (AppColors.muted, Icons.info_outline),
    };
    final text = label ?? status;

    return Semantics(
      label: 'Status: $text',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withAlpha(64)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
