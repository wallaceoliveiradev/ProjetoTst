import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class IndicadorCard extends StatelessWidget {
  final String titulo;
  final int valor;
  final String? detalhe;
  final IconData icone;
  final Color cor;
  final VoidCallback? onTap;

  const IndicadorCard({
    super.key,
    required this.titulo,
    required this.valor,
    this.detalhe,
    required this.icone,
    required this.cor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cor.withAlpha(24),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icone, color: cor, size: 24),
                ),
                const Spacer(),
                if (onTap != null)
                  const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
            Text(
              '$valor',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: cor,
              ),
            ),
            Text(
              titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, color: AppColors.text),
            ),
            if (detalhe != null) ...[
              const SizedBox(height: 4),
              Text(
                detalhe!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
