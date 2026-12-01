import 'package:flutter/foundation.dart';

import '../../../../core/cache/cache_imagenes.dart';
import '../../domain/entities/trivia_answer.dart';
import '../../domain/entities/trivia_pokemon.dart';
import '../../domain/entities/trivia_result.dart';
import '../../domain/entities/trivia_stats.dart';
import '../../domain/reglas_trivia.dart';
import '../../domain/repositories/trivia_repository.dart';
import '../datasources/trivia_local_datasource.dart';

class TriviaRepositoryImpl implements TriviaRepository {
  TriviaRepositoryImpl(this._local);

  final TriviaLocalDataSource _local;

  // Precarga en curso, si se pide otra mientras corre se devuelve la misma
  // Asi nunca hay dos descargas a la vez (RNF-RES-03)
  Future<void>? _precargando;

  @override
  Future<List<TriviaPokemon>> obtenerPokemon() async {
    final filas = await _local.pokemonConImagen();

    // Se le pregunta a la cache por todos los sprites a la vez
    // Future.wait devuelve los resultados en el mismo orden que las filas
    final archivos = await Future.wait(
      filas.map((f) => CacheImagenes.gestor.getFileFromCache(f.imageUrl!)),
    );

    final lista = <TriviaPokemon>[];
    for (var i = 0; i < filas.length; i++) {
      lista.add(
        TriviaPokemon(
          id: filas[i].id,
          name: filas[i].name,
          imageUrl: filas[i].imageUrl!,
          imageCached: archivos[i] != null,
        ),
      );
    }
    return lista;
  }

  @override
  Future<void> precargarImagenes() {
    return _precargando ??= _descargarImagenes().whenComplete(() {
      _precargando = null;
    });
  }

  Future<void> _descargarImagenes() async {
    final todos = await obtenerPokemon();

    final faltan = <TriviaPokemon>[];
    var guardadas = 0;
    for (final p in todos) {
      if (p.imageCached) {
        guardadas++;
      } else {
        faltan.add(p);
      }
    }

    // Si ya hay material suficiente no se gastan datos
    if (guardadas >= ReglasTrivia.imagenesPorPrecarga) return;

    // Una a una, para no saturar la red mientras el catalogo tambien sincroniza
    faltan.shuffle();
    for (final p in faltan.take(ReglasTrivia.imagenesPorPrecarga - guardadas)) {
      try {
        await CacheImagenes.gestor.getSingleFile(p.imageUrl);
      } catch (e) {
        debugPrint('[Trivia] Precarga detenida $e');
        return;
      }
    }
    debugPrint('[Trivia] Precarga terminada');
  }

  @override
  Future<void> guardarPartida(TriviaResult resultado, List<TriviaAnswer> respuestas) {
    return _local.guardarPartida(resultado, respuestas);
  }

  @override
  Stream<List<TriviaResult>> observarRanking({int limite = 10}) {
    return _local.observarRanking(limite).map((filas) {
      return filas.map((f) {
        return TriviaResult(
          id: f.id,
          score: f.score,
          correctAnswers: f.correctAnswers,
          bestStreak: f.bestStreak,
          playedAt: f.playedAt,
        );
      }).toList();
    });
  }

  @override
  Stream<TriviaStats> observarEstadisticas() {
    return _local.observarEstadisticas();
  }
}