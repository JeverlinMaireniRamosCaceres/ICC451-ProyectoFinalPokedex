import 'package:flutter/material.dart';

import '../features/pokemon/presentation/pages/catalog_screen.dart';
import '../features/pokemon/presentation/pages/favorites_screen.dart';
import '../features/trivia/presentation/pages/trivia_screen.dart';
import 'inicio_page.dart';

// Secciones de la barra de abajo, en el mismo orden que sus pestañas
// Un enum evita usar numeros sueltos como 1 o 3 al navegar
enum Seccion { inicio, catalogo, favoritos, trivia }

// Pantalla principal, tiene la barra de abajo y las pestañas
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // La pestaña elegida solo importa a esta pantalla, por eso no necesita provider
  Seccion _seccion = Seccion.inicio;

  // Controla el scroll del catalogo, para volver arriba al tocar otra vez su pestaña
  final _scrollCatalogo = ScrollController();

  @override
  void dispose() {
    _scrollCatalogo.dispose();
    super.dispose();
  }

  void _irA(Seccion seccion) {
    // Si ya estaba en el catalogo y lo toca otra vez, sube al inicio de la lista
    if (seccion == Seccion.catalogo &&
        _seccion == Seccion.catalogo &&
        _scrollCatalogo.hasClients) {
      _scrollCatalogo.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
    setState(() => _seccion = seccion);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack mantiene vivas las pestañas, así el catálogo no pierde el scroll
      body: IndexedStack(
        index: _seccion.index,
        children: [
          InicioPage(
            alAbrirCatalogo: () => _irA(Seccion.catalogo),
            alAbrirFavoritos: () => _irA(Seccion.favoritos),
            alAbrirTrivia: () => _irA(Seccion.trivia),
          ),
          CatalogScreen(controlador: _scrollCatalogo),
          const FavoritesScreen(),
          const TriviaScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _seccion.index,
        onDestinationSelected: (i) => _irA(Seccion.values[i]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Catálogo',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favoritos',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz),
            label: 'Trivia',
          ),
        ],
      ),
    );
  }
}