import 'package:flutter/material.dart';

// Atajos para leer los colores del tema desde cualquier widget
// context.colores.primary en lugar de Theme.of(context).colorScheme.primary
// Todos los colores salen del tema, que se arma una sola vez en app_theme.dart
extension ColoresTema on BuildContext {
  ColorScheme get colores => Theme.of(this).colorScheme;

  // El fondo de las pantallas no es un rol del ColorScheme, vive en el tema
  Color get fondo => Theme.of(this).scaffoldBackgroundColor;
}