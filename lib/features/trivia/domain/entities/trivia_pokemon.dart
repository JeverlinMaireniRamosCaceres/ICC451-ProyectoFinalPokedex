// Pokemon que puede salir en la trivia, solo con lo que el juego necesita
// La trivia tiene su propia entidad porque no puede importar de la feature pokemon
class TriviaPokemon {
  const TriviaPokemon({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.imageCached,
  });

  final int id;
  final String name;
  final String imageUrl;
  // true si el sprite ya esta en la cache, o sea que se puede ver sin conexion
  final bool imageCached;
}