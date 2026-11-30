import '../entities/trivia_answer.dart';
import '../entities/trivia_pokemon.dart';
import '../entities/trivia_result.dart';
import '../entities/trivia_stats.dart';

/// Lo que la trivia puede pedir, todo sale de la base local
/// Es implementado por TriviaRepositoryImpl
abstract class TriviaRepository {
  // Pokemon del catalogo local que tienen sprite,
  // indicando cuales ya tienen la imagen guardada
  Future<List<TriviaPokemon>> obtenerPokemon();

  // Guarda la partida y sus respuestas juntas
  Future<void> guardarPartida(TriviaResult resultado, List<TriviaAnswer> respuestas);

  // Mejores partidas por puntaje, se actualiza sola al guardar una nueva
  Stream<List<TriviaResult>> observarRanking({int limite = 10});

  // Resumen de todas las partidas, de aqui salen los logros
  Stream<TriviaStats> observarEstadisticas();
}