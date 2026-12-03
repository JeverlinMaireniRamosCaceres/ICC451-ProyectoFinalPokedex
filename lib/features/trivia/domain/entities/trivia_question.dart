import 'trivia_pokemon.dart';

// Una pregunta de la partida: el Pokemon de la silueta y sus opciones
// options ya viene mezclada e incluye el nombre correcto
class TriviaQuestion {
  const TriviaQuestion({required this.pokemon, required this.options});

  final TriviaPokemon pokemon;
  final List<String> options;
}