import 'package:flutter/material.dart';

// Contenido de cada pantalla de la introduccion
class _Diapositiva {
  const _Diapositiva({
    required this.icono,
    required this.titulo,
    required this.texto,
  });

  final IconData icono;
  final String titulo;
  final String texto;
}

const _diapositivas = [
  _Diapositiva(
    icono: Icons.grid_view,
    titulo: 'Explora',
    texto:
    'Busca Pokémon por nombre, tipo o generación y mira sus estadísticas, movimientos y evoluciones.',
  ),
  _Diapositiva(
    icono: Icons.cloud_off,
    titulo: 'También sin conexión',
    texto:
    'Lo que ya descargaste se guarda en tu teléfono. Puedes seguir explorando aunque no tengas internet.',
  ),
  _Diapositiva(
    icono: Icons.favorite,
    titulo: 'Colecciona y juega',
    texto:
    'Guarda tus favoritos y pon a prueba tu conocimiento con la trivia de siluetas.',
  ),
];

// Introduccion animada (RF-COM-08), solo dibuja y avisa cuando termina
// No usa Riverpod: la pagina actual solo importa a esta pantalla
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.alTerminar});

  final VoidCallback alTerminar;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controlador = PageController();
  int _pagina = 0;

  bool get _esUltima => _pagina == _diapositivas.length - 1;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _siguiente() {
    if (_esUltima) {
      widget.alTerminar();
      return;
    }
    // Sin animaciones si el telefono las tiene desactivadas
    if (MediaQuery.disableAnimationsOf(context)) {
      _controlador.jumpToPage(_pagina + 1);
    } else {
      _controlador.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // En la ultima pantalla se deja el espacio vacio para que nada salte
            Align(
              alignment: Alignment.centerRight,
              child: _esUltima
                  ? const SizedBox(height: 48)
                  : TextButton(
                onPressed: widget.alTerminar,
                child: const Text('Saltar'),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controlador,
                itemCount: _diapositivas.length,
                onPageChanged: (i) => setState(() => _pagina = i),
                itemBuilder: (_, i) => _Vista(diapositiva: _diapositivas[i]),
              ),
            ),
            _Indicador(actual: _pagina, total: _diapositivas.length),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _siguiente,
                  child: Text(_esUltima ? 'Empezar' : 'Siguiente'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Una pantalla de la introduccion, el icono entra creciendo y apareciendo
class _Vista extends StatelessWidget {
  const _Vista({required this.diapositiva});

  final _Diapositiva diapositiva;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final estilos = Theme.of(context).textTheme;
    final sinAnimaciones = MediaQuery.disableAnimationsOf(context);

    // Scroll por si el texto del sistema esta al 200%
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              // Sin animaciones empieza ya en 1, o sea, ya terminada
              tween: Tween(begin: sinAnimaciones ? 1 : 0, end: 1),
              duration: sinAnimaciones
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (_, valor, hijo) => Opacity(
                // easeOutBack se pasa de 1 un momento, Opacity no acepta eso
                opacity: valor.clamp(0.0, 1.0),
                child: Transform.scale(scale: valor, child: hijo),
              ),
              // El icono es decoracion, el titulo y el texto ya dicen todo
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: colores.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colores.primary, width: 2),
                    // Sombra dura desplazada, igual que las tarjetas
                    boxShadow: [
                      BoxShadow(color: colores.primary, offset: const Offset(4, 4)),
                    ],
                  ),
                  child: Icon(diapositiva.icono, size: 72, color: colores.primary),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Semantics(
              header: true,
              child: Text(
                diapositiva.titulo,
                textAlign: TextAlign.center,
                style: estilos.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              diapositiva.texto,
              textAlign: TextAlign.center,
              style: estilos.bodyLarge?.copyWith(color: colores.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

// Puntos de pagina, el de la pagina actual es mas largo
// Asi se distingue por la forma y no solo por el color (RNF-ACC-05)
class _Indicador extends StatelessWidget {
  const _Indicador({required this.actual, required this.total});

  final int actual;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Página ${actual + 1} de $total',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == actual ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == actual ? colores.primary : colores.outline,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}