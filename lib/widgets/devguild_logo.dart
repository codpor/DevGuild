import 'package:flutter/material.dart';

/// The terminal mark shared by authentication and app startup.
class DevGuildLogo extends StatelessWidget {
  final double size;
  const DevGuildLogo({super.key, this.size = 88});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(size * 24 / 88),
      ),
      child: Icon(Icons.terminal, size: size * 52 / 88, color: Colors.white),
    ),
  );
}
