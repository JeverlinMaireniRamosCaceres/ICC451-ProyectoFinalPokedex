import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/trivia_answer.dart';
import '../../domain/entities/trivia_question.dart';
import '../../domain/entities/trivia_result.dart';
import '../../domain/entities/trivia_stats.dart';
import '../../domain/reglas_trivia.dart';
import 'trivia_providers.dart';

// En que momento de la trivia esta el usuario, cada fase es una vista distinta
enum FasePartida { inicio, preparando, sinDatos, jugando, respondida, terminada }

// Lo que la pantalla necesita para dibujarse, es una foto del momento actual
class EstadoPartida {
  const EstadoPartida({
    required this.fase,
    this.pregunta,
    this.numero = 0,
    this.segundos = ReglasTrivia.segundosPorPregunta,
    this.puntaje = 0,
    this.aciertos = 0,
    this.elegida,
    this.listos = 0,
    this.logrosNuevos = const <TriviaAchievement>{},
  });

  final FasePartida fase;
  final TriviaQuestion? pregunta;
  // Numero de la pregunta actual, empieza en 1
  final int numero;
  final int segundos;
  final int puntaje;
  final int aciertos;
  // Nombre que eligio el usuario, null si no ha respondido o se acabo el tiempo
  final String? elegida;
  // Pokemon con imagen guardada, para explicar cuantos faltan cuando no alcanza
  final int listos;
  // Logros que se desbloquearon con la partida que acaba de terminar
  final Set<TriviaAchievement> logrosNuevos;

  bool get acerto => elegida != null && elegida == pregunta?.pokemon.name;
  bool get esUltima => numero == ReglasTrivia.preguntasPorPartida;
}

// Maneja una partida: arma las preguntas, lleva el tiempo, suma puntos y guarda
// Los datos de la partida viven aqui y el estado se publica en cada cambio
class PartidaNotifier extends Notifier<EstadoPartida> {
  final _azar = Random();
  Timer? _reloj;

  List<TriviaQuestion> _preguntas = [];
  final _respuestas = <TriviaAnswer>[];
  int _indice = 0;
  int _segundos = ReglasTrivia.segundosPorPregunta;
  int _puntaje = 0;
  String? _elegida;
  Set<TriviaAchievement> _logrosNuevos = {};

  @override
  EstadoPartida build() {
    ref.onDispose(() => _reloj?.cancel());
    return const EstadoPartida(fase: FasePartida.inicio);
  }

  Future<void> empezar() async {
    if (state.fase == FasePartida.preparando) return;
    state = const EstadoPartida(fase: FasePartida.preparando);
    await _preparar();
  }

  // Para el boton Reintentar cuando no hay datos suficientes
  // Intenta descargar imagenes primero, sin conexion falla rapido y vuelve a explicar
  Future<void> descargarYReintentar() async {
    if (state.fase == FasePartida.preparando) return;
    state = const EstadoPartida(fase: FasePartida.preparando);
    try {
      await ref.read(triviaRepositoryProvider).precargarImagenes();
    } catch (e) {
      debugPrint('[Trivia] No se pudo descargar $e');
    }
    await _preparar();
  }

  Future<void> _preparar() async {
    _reloj?.cancel();
    final todos = await ref.read(triviaRepositoryProvider).obtenerPokemon();
    final preguntas = ReglasTrivia.armarPreguntas(todos, _azar);

    if (preguntas == null) {
      var listos = 0;
      for (final p in todos) {
        if (p.imageCached) listos++;
      }
      state = EstadoPartida(fase: FasePartida.sinDatos, listos: listos);
      return;
    }

    _preguntas = preguntas;
    _respuestas.clear();
    _indice = 0;
    _puntaje = 0;
    _logrosNuevos = {};
    _empezarPregunta();
  }

  void _empezarPregunta() {
    _segundos = ReglasTrivia.segundosPorPregunta;
    _elegida = null;
    _publicar(FasePartida.jugando);

    // Baja un segundo cada segundo, al llegar a 0 cuenta como respuesta sin elegir
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      _segundos--;
      if (_segundos <= 0) {
        _responder(null);
      } else {
        _publicar(FasePartida.jugando);
      }
    });
  }

  void elegir(String nombre) {
    // Evita que un segundo toque cuente dos veces
    if (state.fase != FasePartida.jugando) return;
    _responder(nombre);
  }

  void _responder(String? nombre) {
    _reloj?.cancel();
    final pregunta = _preguntas[_indice];
    final correcta = nombre == pregunta.pokemon.name;

    _elegida = nombre;
    _puntaje += ReglasTrivia.puntosDe(
      correcta: correcta,
      segundosRestantes: _segundos,
    );
    _respuestas.add(TriviaAnswer(pokemonId: pregunta.pokemon.id, correct: correcta));
    _publicar(FasePartida.respondida);
  }

  Future<void> siguiente() async {
    if (state.fase != FasePartida.respondida) return;
    if (_indice + 1 < _preguntas.length) {
      _indice++;
      _empezarPregunta();
      return;
    }
    await _terminar();
  }

  Future<void> _terminar() async {
    // Se muestra el resultado de inmediato, el guardado sigue por detras
    // Cambiar de fase antes evita que un doble toque guarde la partida dos veces
    _publicar(FasePartida.terminada);

    final repositorio = ref.read(triviaRepositoryProvider);
    final correctas = _respuestas.map((r) => r.correct).toList();

    try {
      // Los logros nuevos son los que hay despues de guardar y no habia antes
      final antes = (await repositorio.observarEstadisticas().first).logrosDesbloqueados();
      await repositorio.guardarPartida(
        TriviaResult(
          score: _puntaje,
          correctAnswers: _contarAciertos(),
          bestStreak: ReglasTrivia.mejorRacha(correctas),
          playedAt: DateTime.now(),
        ),
        List.of(_respuestas),
      );
      final despues = (await repositorio.observarEstadisticas().first).logrosDesbloqueados();
      _logrosNuevos = despues.difference(antes);

      // Si el usuario ya empezo otra partida, no se le pisa la pantalla
      if (state.fase == FasePartida.terminada) _publicar(FasePartida.terminada);
    } catch (e) {
      debugPrint('[Trivia] No se pudo guardar la partida $e');
    }
  }

  void volverAlInicio() {
    _reloj?.cancel();
    state = const EstadoPartida(fase: FasePartida.inicio);
  }

  int _contarAciertos() => _respuestas.where((r) => r.correct).length;

  void _publicar(FasePartida fase) {
    state = EstadoPartida(
      fase: fase,
      pregunta: _preguntas[_indice],
      numero: _indice + 1,
      segundos: _segundos,
      puntaje: _puntaje,
      aciertos: _contarAciertos(),
      elegida: _elegida,
      logrosNuevos: _logrosNuevos,
    );
  }
}

final partidaProvider = NotifierProvider<PartidaNotifier, EstadoPartida>(
  PartidaNotifier.new,
);