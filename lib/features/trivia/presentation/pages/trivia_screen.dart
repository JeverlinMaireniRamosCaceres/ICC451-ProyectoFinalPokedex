import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/partida_notifier.dart';
import '../providers/trivia_providers.dart';
import 'trivia_page.dart';

// Unico punto de conexion de la trivia con Riverpod
// Lee el estado y se lo pasa a TriviaPage, que solo dibuja
class TriviaScreen extends ConsumerWidget {
  const TriviaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantiene viva la precarga de imagenes desde que abre la app,
    // porque MainScreen usa un IndexedStack, igual que con los favoritos
    ref.watch(precargaTriviaProvider);

    final partida = ref.read(partidaProvider.notifier);
    final estadisticas = ref.watch(estadisticasTriviaProvider).value;

    return TriviaPage(
      estado: ref.watch(partidaProvider),
      textos: ref.watch(textosTriviaProvider),
      ranking: ref.watch(rankingTriviaProvider).value ?? const [],
      logros: estadisticas?.logrosDesbloqueados() ?? const {},
      alJugar: partida.empezar,
      alReintentar: partida.descargarYReintentar,
      alElegir: partida.elegir,
      alSiguiente: partida.siguiente,
      alVolver: partida.volverAlInicio,
    );
  }
}