import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';

// Una sola base para toda la app, se cierra cuando ya nadie la usa
// Vive en core porque la usan el catalogo y la trivia
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});