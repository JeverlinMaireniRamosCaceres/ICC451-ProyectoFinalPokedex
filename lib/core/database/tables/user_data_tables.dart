import 'package:drift/drift.dart';

import 'catalog_tables.dart';

// Datos del usuario: favoritos y trivia (OF-21, PS-11)
// Estan separados del catalogo para que la sincronizacion nunca los toque
// No llevan indices extra porque son pocas filas

class Favorites extends Table {
  IntColumn get pokemonId => integer().references(Pokemons, #id)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {pokemonId};
}

// Una fila por partida de trivia jugada
@DataClassName('TriviaResultRow')
class TriviaResults extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get score => integer()();
  IntColumn get correctAnswers => integer()();
  // Mayor cantidad de aciertos seguidos en la partida
  // Se guarda para calcular el logro de racha sin recorrer las respuestas
  IntColumn get bestStreak => integer()();
  DateTimeColumn get playedAt => dateTime()();
}

// Una fila por pregunta respondida en cada partida
@DataClassName('TriviaAnswerRow')
class TriviaAnswers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get triviaResultId => integer().references(TriviaResults, #id)();
  IntColumn get pokemonId => integer().references(Pokemons, #id)();
  BoolColumn get correct => boolean()();
}