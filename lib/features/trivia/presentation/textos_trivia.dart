import '../domain/entities/trivia_stats.dart';

// Idiomas disponibles en la trivia (RF-TRV-06)
// Solo la trivia es bilingue, el resto de la app queda en español
enum IdiomaTrivia { es, en }

// Todos los textos de la trivia en los dos idiomas
// Cada texto tiene sus dos versiones en la misma linea,
// asi es imposible agregar uno y olvidar la traduccion
// Los que llevan numeros son metodos que reciben los valores
class TextosTrivia {
  const TextosTrivia(this.idioma);

  final IdiomaTrivia idioma;

  bool get _en => idioma == IdiomaTrivia.en;

  // Boton de idioma
  String get codigoIdioma => _en ? 'EN' : 'ES';
  String get cambiarIdioma => _en ? 'Cambiar a español' : 'Switch to English';

  // Inicio
  String get titulo => 'Trivia';
  String get descripcion => _en
      ? 'Guess the Pokémon from its silhouette'
      : 'Adivina el Pokémon por su silueta';
  String get jugar => _en ? 'Play' : 'Jugar';
  String get ranking => _en ? 'Leaderboard' : 'Ranking';
  String get logros => _en ? 'Achievements' : 'Logros';
  String get preparando => _en ? 'Preparing the game' : 'Preparando la partida';
  String reglas(int preguntas, int segundos) => _en
      ? '$preguntas questions, $segundos seconds each'
      : '$preguntas preguntas, $segundos segundos cada una';

  // Datos insuficientes (RF-TRV-05, PA-15)
  String get sinDatos => _en
      ? 'More saved Pokémon are needed to play. Connect to the internet for a moment to download them.'
      : 'Hacen falta más Pokémon guardados para jugar. Conéctate a internet un momento para descargarlos.';
  String pokemonListos(int listos, int minimo) => _en
      ? '$listos of $minimo Pokémon ready'
      : '$listos de $minimo Pokémon listos';
  String get reintentar => _en ? 'Try again' : 'Reintentar';

  // Pregunta
  String get abandonar => _en ? 'Quit game' : 'Abandonar partida';
  String get quienEs => _en ? "Who's that Pokémon?" : '¿Quién es este Pokémon?';
  String get puntos => _en ? 'Score' : 'Puntos';
  String get pregunta => _en ? 'Question' : 'Pregunta';
  String get silueta => _en
      ? 'Silhouette of a Pokémon to guess'
      : 'Silueta de un Pokémon por adivinar';
  String segundosRestantes(int segundos) => _en
      ? '$segundos seconds left'
      : 'Quedan $segundos segundos';
  String get correcto => _en ? 'Correct!' : '¡Correcto!';
  String get incorrecto => _en ? 'Wrong' : 'Incorrecto';
  String get tiempoAgotado => _en ? "Time's up" : 'Se acabó el tiempo';
  String laRespuestaEra(String nombre) =>
      _en ? 'It was $nombre' : 'Era $nombre';
  String get siguiente => _en ? 'Next' : 'Siguiente';
  String get verResultado => _en ? 'See results' : 'Ver resultado';

  // Resultado
  String get partidaTerminada => _en ? 'Game over' : 'Partida terminada';
  String aciertos(int correctas, int total) => _en
      ? '$correctas of $total correct'
      : '$correctas de $total aciertos';
  String get puntajeFinal => _en ? 'Final score' : 'Puntaje final';
  String get logroDesbloqueado =>
      _en ? 'Achievement unlocked!' : '¡Logro desbloqueado!';
  String get jugarDeNuevo => _en ? 'Play again' : 'Jugar de nuevo';
  String get volver => _en ? 'Back' : 'Volver';

  // Ranking y logros
  String get sinPartidas => _en
      ? "You haven't played any games yet"
      : 'Todavía no has jugado ninguna partida';
  String get desbloqueado => _en ? 'Unlocked' : 'Desbloqueado';
  String get bloqueado => _en ? 'Locked' : 'Bloqueado';
  String verTodas(int total) => _en ? 'See all ($total)' : 'Ver todas ($total)';

  // Logros (umbrales en ReglasTrivia, documentados en el README)
  String tituloLogro(TriviaAchievement logro) => switch (logro) {
    TriviaAchievement.primeraPartida => _en ? 'First steps' : 'Primeros pasos',
    TriviaAchievement.enRacha => _en ? 'On a roll' : 'En racha',
    TriviaAchievement.partidaPerfecta => _en ? 'Perfect game' : 'Partida perfecta',
    TriviaAchievement.veterano => _en ? 'Veteran' : 'Veterano',
  };

  String descripcionLogro(TriviaAchievement logro) => switch (logro) {
    TriviaAchievement.primeraPartida =>
    _en ? 'Play your first game' : 'Juega tu primera partida',
    TriviaAchievement.enRacha =>
    _en ? 'Get 5 right in a row in one game' : 'Acierta 5 seguidas en una partida',
    TriviaAchievement.partidaPerfecta =>
    _en ? 'Get all 10 right in one game' : 'Acierta las 10 de una partida',
    TriviaAchievement.veterano => _en ? 'Play 10 games' : 'Juega 10 partidas',
  };
}