import '../reglas_trivia.dart';

// Logros de la trivia, los umbrales estan en ReglasTrivia
enum TriviaAchievement {
  // Jugar 1 partida
  primeraPartida,
  // 5 aciertos seguidos en una partida
  enRacha,
  // 10 de 10 en una partida
  partidaPerfecta,
  // Jugar 10 partidas
  veterano,
}

// Resumen de todas las partidas guardadas
class TriviaStats {
  const TriviaStats({
    required this.gamesPlayed,
    required this.bestStreak,
    required this.maxCorrect,
  });

  final int gamesPlayed;
  final int bestStreak;
  final int maxCorrect;

  // Los logros no se guardan aparte, se calculan con los resultados
  // Asi es imposible que un logro quede marcado sin la partida que lo gano
  Set<TriviaAchievement> logrosDesbloqueados() {
    final logros = <TriviaAchievement>{};
    if (gamesPlayed >= 1) {
      logros.add(TriviaAchievement.primeraPartida);
    }
    if (bestStreak >= ReglasTrivia.rachaParaLogro) {
      logros.add(TriviaAchievement.enRacha);
    }
    if (maxCorrect >= ReglasTrivia.preguntasPorPartida) {
      logros.add(TriviaAchievement.partidaPerfecta);
    }
    if (gamesPlayed >= ReglasTrivia.partidasParaVeterano) {
      logros.add(TriviaAchievement.veterano);
    }
    return logros;
  }
}