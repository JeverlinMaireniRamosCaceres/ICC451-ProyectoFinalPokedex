import 'dart:math';

import 'entities/trivia_pokemon.dart';
import 'entities/trivia_question.dart';

// Reglas de la trivia, son los valores que se documentan en el README
// Estan juntas para que cambiar una regla sea cambiar una sola linea
class ReglasTrivia {
  ReglasTrivia._();

  static const preguntasPorPartida = 10;
  static const segundosPorPregunta = 15;
  static const opcionesPorPregunta = 4;

  // Umbral de RF-TRV-05: Pokemon con imagen guardada necesarios para jugar
  // Es igual a las preguntas porque en una partida no se repite ningun Pokemon
  static const minimoPokemon = preguntasPorPartida;

  // Con conexion, se asegura tener al menos estas imagenes guardadas
  static const imagenesPorPrecarga = 30;

  static const puntosPorAcierto = 100;
  static const bonusMaximo = 50;

  // Umbrales de los logros (RF-TRV-04)
  static const rachaParaLogro = 5;
  static const partidasParaVeterano = 10;

  // 100 por acertar, mas un bonus de hasta 50 segun el tiempo que sobro
  // Error o tiempo agotado: 0
  static int puntosDe({required bool correcta, required int segundosRestantes}) {
    if (!correcta) return 0;
    final bonus = bonusMaximo * segundosRestantes / segundosPorPregunta;
    return puntosPorAcierto + bonus.round();
  }

  // Mayor cantidad de aciertos seguidos, recorriendo las respuestas en orden
  static int mejorRacha(List<bool> respuestas) {
    var actual = 0;
    var mejor = 0;
    for (final correcta in respuestas) {
      actual = correcta ? actual + 1 : 0;
      if (actual > mejor) mejor = actual;
    }
    return mejor;
  }

  // Arma las preguntas de una partida, null si no hay datos suficientes
  // La silueta sale de un Pokemon con imagen guardada, para que funcione sin conexion
  // Las opciones incorrectas pueden ser cualquier Pokemon, solo se muestra su nombre
  static List<TriviaQuestion>? armarPreguntas(
      List<TriviaPokemon> todos,
      Random azar,
      ) {
    final conImagen = todos.where((p) => p.imageCached).toList()..shuffle(azar);
    if (conImagen.length < minimoPokemon) return null;

    final preguntas = <TriviaQuestion>[];
    for (final pokemon in conImagen.take(preguntasPorPartida)) {
      // Un Set evita que una opcion incorrecta salga dos veces
      final incorrectas = <String>{};
      while (incorrectas.length < opcionesPorPregunta - 1) {
        final otro = todos[azar.nextInt(todos.length)];
        if (otro.name != pokemon.name) incorrectas.add(otro.name);
      }
      final opciones = [pokemon.name, ...incorrectas]..shuffle(azar);
      preguntas.add(TriviaQuestion(pokemon: pokemon, options: opciones));
    }
    return preguntas;
  }
}