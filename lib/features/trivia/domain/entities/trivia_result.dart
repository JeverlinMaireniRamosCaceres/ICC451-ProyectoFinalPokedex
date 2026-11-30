// Una partida terminada, es lo que se guarda y lo que muestra el ranking
class TriviaResult {
  const TriviaResult({
    this.id,
    required this.score,
    required this.correctAnswers,
    required this.bestStreak,
    required this.playedAt,
  });

  // null mientras la partida no se ha guardado
  final int? id;
  final int score;
  final int correctAnswers;
  final int bestStreak;
  final DateTime playedAt;
}