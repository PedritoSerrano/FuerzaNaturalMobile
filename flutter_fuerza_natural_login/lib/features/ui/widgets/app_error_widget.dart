import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
class AppErrorWidget extends StatelessWidget {
  final String mensaje;
  final VoidCallback? onRetry;
  final IconData icon;

  const AppErrorWidget({
    super.key,
    required this.mensaje,
    this.onRetry,
    this.icon = Iconos.error,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: Paleta.tinta2),
            const SizedBox(height: 16),
            Text('Algo ha salido mal', style: Textos.seccion),
            const SizedBox(height: 10),
            Text(
              mensaje,
              style: const TextStyle(
                fontSize: 15,
                color: Paleta.tinta2,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Iconos.reintentar, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SliverAppError extends StatelessWidget {
  final String mensaje;
  final VoidCallback? onRetry;

  const SliverAppError({
    super.key,
    required this.mensaje,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: AppErrorWidget(mensaje: mensaje, onRetry: onRetry),
    );
  }
}
