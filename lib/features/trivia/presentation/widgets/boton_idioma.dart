import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/trivia_providers.dart';

// Boton ES / EN de la trivia, va en el AppBar
// Muestra el idioma actual y el tooltip dice a cual cambia
class BotonIdioma extends ConsumerWidget {
  const BotonIdioma({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = ref.watch(textosTriviaProvider);

    return Tooltip(
      message: textos.cambiarIdioma,
      child: TextButton.icon(
        onPressed: () => ref.read(idiomaTriviaProvider.notifier).alternar(),
        // 48 x 48 como minimo para el toque (RNF-ACC-03)
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        icon: const Icon(Icons.translate, size: 20),
        label: Text(textos.codigoIdioma),
      ),
    );
  }
}