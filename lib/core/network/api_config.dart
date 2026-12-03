/// Direccion de la API GraphQL de PokeAPI, en un solo lugar
/// Se puede cambiar al correr la app con --dart-define=API_URL=...
/// Si no se pasa nada, se usa la direccion real
/// Esto es para la prueba PA-08
/// Para correr la app con una direccion que no existe la API no responde
/// aunque haya internet
const String apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://graphql.pokeapi.co/v1beta2',
);