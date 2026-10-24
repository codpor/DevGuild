import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../theme.dart';
import '../widgets/devguild_logo.dart';

class SplashScreen extends StatelessWidget {
  final VoidCallback? onRetry;
  const SplashScreen({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
      child: SizedBox.expand(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DevGuildLogo(),
                  const SizedBox(height: 20),
                  const Text(
                    AppStrings.appName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (onRetry == null) ...[
                    const CircularProgressIndicator(
                      color: Colors.white,
                      semanticsLabel: 'Membuka DevGuild',
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Menyiapkan ruang belajarmu…',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ] else ...[
                    const Text(
                      'Data lokal tidak dapat dibuka.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Periksa penyimpanan perangkat atau izin browser. Data yang ada tetap dipertahankan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: onRetry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
