import 'package:flutter/material.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../domain/entities/pokemon.dart';
import '../providers/catalog_state.dart';
import '../../../../core/network/connectivity_monitor.dart';
import '../../../../core/theme/colores_tema.dart';
import '../../../../core/widgets/sakura.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../../../../core/utils/texto.dart';
import '../widgets/hoja_filtros.dart';
import '../widgets/rejilla_pokemon.dart';
import '../../../../core/widgets/indicador_conexion.dart';
import 'package:flutter/foundation.dart';
import '../widgets/detalle/juegos.dart';

// Pantalla del catálogo, solo dibuja según el estado que recibe
class CatalogPage extends StatelessWidget {
  const CatalogPage({
    super.key,
    required this.estado,
    required this.alReintentar,
    required this.alCargarMas,
    required this.alActualizar,
    required this.monitor,
    required this.alBuscar,
    required this.tipo,
    required this.generacion,
    required this.orden,
    required this.alCambiarTipo,
    required this.alCambiarGeneracion,
    required this.alCambiarOrden,
    required this.busqueda,
    required this.catalogoParcial,
    required this.alAbrirDetalle,
    required this.alAlterarDato,
    required this.controlador,
  });

  final CatalogState estado;
  final VoidCallback alReintentar;
  final VoidCallback alCargarMas;

  // Actualizacion manual
  // se llama al deslizar hacia abajo
  final Future<void> Function() alActualizar;

  final ConnectivityMonitor monitor;
  final ValueChanged<String> alBuscar;
  final String? tipo;
  final int? generacion;
  final OrdenCatalogo orden;
  final ValueChanged<String?> alCambiarTipo;
  final ValueChanged<int?> alCambiarGeneracion;
  final ValueChanged<OrdenCatalogo> alCambiarOrden;
  // texto con el que empieza el buscador, el de la ultima vez
  final String busqueda;
  final bool catalogoParcial;
  final ValueChanged<Pokemon> alAbrirDetalle;
  // Controla el scroll, lo usa la barra de abajo para volver arriba
  final ScrollController controlador;

  // Para la prueba del PA-16, altera un dato en la base local
  final VoidCallback alAlterarDato;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Se avisa cuando el usuario se acerca al final, solo si hay lista
      body: RefreshIndicator(
        onRefresh: alActualizar,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (estado is CatalogSuccess &&
                n.metrics.pixels >= n.metrics.maxScrollExtent - 300) {
              alCargarMas();
            }
            return false;
          },
          child: CustomScrollView(
              controller: controlador,
            slivers: [
              SliverAppBar.large(
                title: LayoutBuilder(
                    builder: (context, restricciones) {
                      final ancho = restricciones.maxWidth;
                      final hayLinea = ancho > 170;
                      final haySakura = ancho > 260 &&
                          MediaQuery.textScalerOf(context).scale(1) < 1.4;
                      return Row(
                        children: [
                          const Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Pokédex',
                                maxLines: 1,
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          if (hayLinea) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(height: 2, color: context.colores.primary),
                            ),
                          ],
                          if (haySakura) ...[
                            const SizedBox(width: 4),
                            const RamoSakura(escala: 0.5),
                          ],
                        ],
                      );
                    },
                ),
                actions: [
                  // Solo existe en modo debug, no aparece en una version final
                  if (kDebugMode)
                    IconButton(
                      icon: const Icon(Icons.bug_report),
                      tooltip: 'Alterar un dato (para la prueba PA-16)',
                      onPressed: alAlterarDato,
                    ),
                  const IndicadorConexion(),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextFormField(
                    initialValue: busqueda,
                    onChanged: alBuscar,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nombre',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _BarraFiltros(
                  tipo: tipo,
                  generacion: generacion,
                  orden: orden,
                  alCambiarTipo: alCambiarTipo,
                  alCambiarGeneracion: alCambiarGeneracion,
                  alCambiarOrden: alCambiarOrden,
                ),
              ),
              // Aviso cuando todavia faltan Pokemon por descargar
              if (catalogoParcial && estado is CatalogSuccess)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Catálogo incompleto, los resultados solo incluyen los Pokémon ya descargados',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // El switch es exhaustivo porque CatalogState es sealed
              switch (estado) {
                CatalogLoading() => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando catálogo',
                    ),
                  ),
                ),
                CatalogEmpty() => SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    mensaje:
                    'Todavía no hay Pokémon guardados. Conéctate a internet para descargar el catálogo.',
                    textoAccion: 'Actualizar',
                    alAccionar: alReintentar,
                  ),
                ),
                CatalogError(fallo: final failure) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState(
                    mensaje: failure.mensaje,
                    alReintentar: alReintentar,
                  ),
                ),
                CatalogSuccess(:final pokemons) when pokemons.isEmpty =>
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    mensaje: 'No se encontró ningún Pokémon con esa búsqueda o filtros',
                    icono: Icons.search_off,
                  ),
                ),
                CatalogSuccess(:final pokemons) => RejillaPokemon(
                  pokemons: pokemons,
                  alAbrirDetalle: alAbrirDetalle,
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

// Boton que abre la hoja de filtros y, al lado, los filtros que estan activos
// Cada filtro activo se quita con un toque, sin abrir la hoja
class _BarraFiltros extends StatelessWidget {
  const _BarraFiltros({
    required this.tipo,
    required this.generacion,
    required this.orden,
    required this.alCambiarTipo,
    required this.alCambiarGeneracion,
    required this.alCambiarOrden,
  });

  final String? tipo;
  final int? generacion;
  final OrdenCatalogo orden;
  final ValueChanged<String?> alCambiarTipo;
  final ValueChanged<int?> alCambiarGeneracion;
  final ValueChanged<OrdenCatalogo> alCambiarOrden;

  void _abrirHoja(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colores.surface,
      builder: (_) => HojaFiltros(
        tipo: tipo,
        generacion: generacion,
        orden: orden,
        // Cada cambio lee el estado actual, asi las tres llamadas no se pisan
        alAplicar: (t, g, o) {
          alCambiarTipo(t);
          alCambiarGeneracion(g);
          alCambiarOrden(o);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Se copian a variables locales para que Dart sepa que no son null
    final tipoActivo = tipo;
    final generacionActiva = generacion;
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
    final colores = context.colores;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      // Wrap pasa los elementos a otra linea si no caben (RNF-ACC-04)
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: () => _abrirHoja(context),
            icon: const Icon(Icons.tune),
            label: const Text('Filtros y orden'),
          ),
          if (tipoActivo != null)
            ActionChip(
              label: Text('Tipo: ${capitalizar(tipoActivo)}'),
              avatar: const Icon(Icons.close, size: 18),
              tooltip: 'Quitar filtro de tipo',
              onPressed: () => alCambiarTipo(null),
              backgroundColor: colores.surface,
              side: BorderSide(color: colores.primary, width: 2),
              shape: forma,
            ),
          if (generacionActiva != null)
            ActionChip(
              label: Text('Generación $generacionActiva · ${nombreRegion(generacionActiva)}'),
              avatar: const Icon(Icons.close, size: 18),
              tooltip: 'Quitar filtro de generación',
              onPressed: () => alCambiarGeneracion(null),
              backgroundColor: colores.surface,
              side: BorderSide(color: colores.primary, width: 2),
              shape: forma,
            ),
        ],
      ),
    );
  }
}