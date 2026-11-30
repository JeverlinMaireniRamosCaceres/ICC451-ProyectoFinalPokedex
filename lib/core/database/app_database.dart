import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'tables/detail_tables.dart';

// Las tablas se separaron por grupo, el catalogo que viene de la API,
// el control de la sincronizacion y los datos del usuario
import 'tables/catalog_tables.dart';
import 'tables/sync_tables.dart';
import 'tables/user_data_tables.dart';

part 'app_database.g.dart';

/// Es la base de datos local de la aplicacion
/// Son todas las tablas que usa drift
@DriftDatabase(
  tables: [
    Pokemons,
    Types,
    PokemonTypes,
    PokemonStats,
    Favorites,
    SyncMetadata,
    PokemonDetails,
    TriviaResults,
    TriviaAnswers,
  ],
)
class AppDatabase extends _$AppDatabase {
  // Crea la base de datos en el telefono, pone el nombre de pokedex
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'pokedex'));

  // Es la version de la estructura de las tablas
  // Si cambia una tabla, se sube la version y se escribe una migracion
  @override
  int get schemaVersion => 3;

  // Que hacer cuando la app ya tenia una base con una version anterior
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, desde, hacia) async {
      // la version 2 agrega la tabla del detalle
      if (desde < 2) {
        await m.createTable(pokemonDetails);
      }
      // la version 3 agrega las tablas de la trivia
      // primero los resultados, porque las respuestas apuntan a ellos
      if (desde < 3) {
        await m.createTable(triviaResults);
        await m.createTable(triviaAnswers);
      }
    },
  );
}