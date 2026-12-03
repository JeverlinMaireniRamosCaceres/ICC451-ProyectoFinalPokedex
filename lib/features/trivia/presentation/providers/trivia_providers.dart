import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/preferencias_provider.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/providers/conectividad_providers.dart';
import '../../data/datasources/trivia_local_datasource.dart';
import '../../data/repositories/trivia_repository_impl.dart';
import '../../domain/entities/trivia_result.dart';
import '../../domain/entities/trivia_stats.dart';
import '../../domain/repositories/trivia_repository.dart';
import '../textos_trivia.dart';

final triviaLocalDataSourceProvider = Provider<TriviaLocalDataSource>((ref) {
  return TriviaLocalDataSource(ref.watch(appDatabaseProvider));
});

// Se expone el contrato del dominio, no la clase concreta
final triviaRepositoryProvider = Provider<TriviaRepository>((ref) {
  return TriviaRepositoryImpl(ref.watch(triviaLocalDataSourceProvider));
});

// Mejores partidas, se actualiza sola al guardar una nueva
final rankingTriviaProvider = StreamProvider<List<TriviaResult>>((ref) {
  return ref.watch(triviaRepositoryProvider).observarRanking();
});

// Resumen de las partidas, de aqui salen los logros
final estadisticasTriviaProvider = StreamProvider<TriviaStats>((ref) {
  return ref.watch(triviaRepositoryProvider).observarEstadisticas();
});

// Precarga sprites para poder jugar sin conexion
// Corre al abrir la app y cada vez que vuelve la conexion, porque observa el contador
// Igual que la sincronizacion de favoritos
final precargaTriviaProvider = Provider<void>((ref) {
  ref.watch(conexionRecuperadaProvider);
  unawaited(
    ref.watch(triviaRepositoryProvider).precargarImagenes().catchError((Object e) {
      debugPrint('[Trivia] No se pudo precargar $e');
    }),
  );
});

// Idioma elegido en la trivia
// Se guarda en las preferencias para recordarlo al cerrar la app
class IdiomaTriviaNotifier extends Notifier<IdiomaTrivia> {
  static const _clave = 'idiomaTrivia';

  @override
  IdiomaTrivia build() {
    final guardado = ref.read(preferenciasProvider).getString(_clave);
    // Cualquier valor que no sea 'en' cae en español, incluso si no hay nada guardado
    return guardado == IdiomaTrivia.en.name ? IdiomaTrivia.en : IdiomaTrivia.es;
  }

  void alternar() {
    state = state == IdiomaTrivia.es ? IdiomaTrivia.en : IdiomaTrivia.es;
    unawaited(ref.read(preferenciasProvider).setString(_clave, state.name));
  }
}

final idiomaTriviaProvider = NotifierProvider<IdiomaTriviaNotifier, IdiomaTrivia>(
  IdiomaTriviaNotifier.new,
);

// Textos en el idioma actual, las pantallas de la trivia leen de aqui
// Al cambiar el idioma, todo lo que lo observa se redibuja solo
final textosTriviaProvider = Provider<TextosTrivia>((ref) {
  return TextosTrivia(ref.watch(idiomaTriviaProvider));
});