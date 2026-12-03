import 'package:flutter/material.dart';

import '../core/theme/colores_tema.dart';
import '../core/widgets/indicador_conexion.dart';
import '../core/widgets/sakura.dart';
import 'onboarding_page.dart';

// Pantalla de inicio, lleva a las tres secciones de la app
// Solo dibuja, la navegacion la decide MainScreen con los callbacks
class InicioPage extends StatelessWidget {
  const InicioPage({
    super.key,
    required this.alAbrirCatalogo,
    required this.alAbrirFavoritos,
    required this.alAbrirTrivia,
  });

  final VoidCallback alAbrirCatalogo;
  final VoidCallback alAbrirFavoritos;
  final VoidCallback alAbrirTrivia;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final colores = context.colores;

    return Scaffold(
      // El indicador tambien va aqui, es una pantalla principal (IND-01)
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Ver introducción',
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (contexto) => OnboardingPage(
                  alTerminar: () => Navigator.of(contexto).pop(),
                ),
              ),
            ),
          ),
          const IndicadorConexion(),
        ],
      ),
      // Scroll por si el texto del sistema esta al 200%
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            // En tablet los botones no se estiran de lado a lado
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const RamoSakura(),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: Icon(Icons.catching_pokemon, size: 96, color: colores.primary),
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: true,
                  child: Text(
                    'Pokédex',
                    textAlign: TextAlign.center,
                    style: estilos.displaySmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Explora, colecciona y pon a prueba tu conocimiento',
                  textAlign: TextAlign.center,
                  style: estilos.bodyLarge?.copyWith(color: colores.onSurfaceVariant),
                ),
                const SizedBox(height: 32),
                _BotonSeccion(
                  icono: Icons.grid_view,
                  texto: 'Catálogo',
                  alTocar: alAbrirCatalogo,
                ),
                const SizedBox(height: 16),
                _BotonSeccion(
                  icono: Icons.favorite,
                  texto: 'Favoritos',
                  alTocar: alAbrirFavoritos,
                ),
                const SizedBox(height: 16),
                _BotonSeccion(
                  icono: Icons.quiz,
                  texto: 'Trivia',
                  alTocar: alAbrirTrivia,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Boton grande con icono, texto y flecha, como en el mockup
// Es un OutlinedButton, asi ya trae semantica de boton, foco y 48 dp minimo
class _BotonSeccion extends StatelessWidget {
  const _BotonSeccion({
    required this.icono,
    required this.texto,
    required this.alTocar,
  });

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;
    // Sombra dura desplazada, igual que las tarjetas del catalogo
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        boxShadow: [BoxShadow(color: colores.primary, offset: const Offset(4, 4))],
      ),
      child: OutlinedButton(
        onPressed: alTocar,
        style: OutlinedButton.styleFrom(
          // Fondo opaco para que la sombra no se vea a traves del boton
          backgroundColor: colores.surface,
          foregroundColor: colores.onSurface,
          padding: const EdgeInsets.all(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colores.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icono, color: colores.onPrimary),
            ),
            const SizedBox(width: 16),
            // Expanded deja que el texto baje de linea al 200% en vez de desbordarse
            Expanded(
              child: Text(
                texto,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}