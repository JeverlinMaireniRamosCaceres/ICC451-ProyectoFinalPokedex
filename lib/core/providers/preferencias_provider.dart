import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Preferencias guardadas en el telefono, compartidas por toda la app
// Vive en core porque la usan varias features (catalogo y trivia)
// y una feature no puede importar de otra
// Se cargan en main antes de abrir la app y se pasan con overrideWithValue
// Aqui lanza error para que no se use sin haberlas cargado
final preferenciasProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Las preferencias se cargan en main');
});