import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/trivia_answer.dart';
import '../../domain/entities/trivia_result.dart';
import '../../domain/entities/trivia_stats.dart';

// Consultas de la trivia sobre la base local
class TriviaLocalDataSource {
  TriviaLocalDataSource(this._db);

  final AppDatabase _db;

  // Pokemon del catalogo que tienen url de sprite
  // La trivia solo lee el catalogo, nunca lo modifica
  Future<List<PokemonRow>> pokemonConImagen() {
    return (_db.select(_db.pokemons)
      ..where((p) => p.imageUrl.isNotNull()))
        .get();
  }

  // La partida y sus respuestas van en una transaccion
  // Si algo falla no queda una partida sin respuestas (RNF-RES-04)
  Future<void> guardarPartida(TriviaResult resultado, List<TriviaAnswer> respuestas) {
    return _db.transaction(() async {
      final idPartida = await _db.into(_db.triviaResults).insert(
        TriviaResultsCompanion.insert(
          score: resultado.score,
          correctAnswers: resultado.correctAnswers,
          bestStreak: resultado.bestStreak,
          playedAt: resultado.playedAt,
        ),
      );

      await _db.batch((b) {
        b.insertAll(
          _db.triviaAnswers,
          respuestas.map((r) {
            return TriviaAnswersCompanion.insert(
              triviaResultId: idPartida,
              pokemonId: r.pokemonId,
              correct: r.correct,
            );
          }).toList(),
        );
      });
    });
  }

  // Mejores partidas, si empatan gana la que se jugo primero
  // playedAt se guarda en segundos, el id desempata dentro del mismo segundo
  Stream<List<TriviaResultRow>> observarRanking(int limite) {
    return (_db.select(_db.triviaResults)
      ..orderBy([
            (r) => OrderingTerm.desc(r.score),
            (r) => OrderingTerm.asc(r.playedAt),
            (r) => OrderingTerm.asc(r.id),
      ])
      ..limit(limite))
        .watch();
  }

  // Conteo y maximos en una sola consulta
  // Sin partidas, COUNT da 0 y MAX da null, por eso el ?? 0
  Stream<TriviaStats> observarEstadisticas() {
    final partidas = _db.triviaResults.id.count();
    final racha = _db.triviaResults.bestStreak.max();
    final aciertos = _db.triviaResults.correctAnswers.max();

    final consulta = _db.selectOnly(_db.triviaResults)
      ..addColumns([partidas, racha, aciertos]);

    return consulta.watchSingle().map((fila) {
      return TriviaStats(
        gamesPlayed: fila.read(partidas) ?? 0,
        bestStreak: fila.read(racha) ?? 0,
        maxCorrect: fila.read(aciertos) ?? 0,
      );
    });
  }
}