import 'package:flutter/material.dart';

import '../../domain/entities/pokemon.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_stat.dart';
import '../widgets/detalle/cabecera_detalle.dart';
import '../widgets/detalle/panel_datos.dart';
import '../widgets/detalle/panel_estadisticas.dart';
import '../widgets/detalle/panel_evolucion.dart';
import '../widgets/detalle/panel_habilidades.dart';
import '../widgets/detalle/panel_matchups.dart';
import '../../../../core/widgets/indicador_conexion.dart';
import '../widgets/detalle/pestanas_subrayadas.dart';
import '../widgets/detalle/panel_detalle.dart';
import '../widgets/detalle/panel_movimientos.dart';
import '../widgets/detalle/selector_formas.dart';
import '../../../../core/utils/texto.dart';
import '../widgets/boton_favorito.dart';
import '../widgets/detalle/dialogo_compartir.dart';
import '../widgets/detalle/panel_ubicacion.dart';

// Pantalla de detalle, solo dibuja lo que recibe
class DetailPage extends StatelessWidget {
  const DetailPage({
    super.key,
    required this.pokemon,
    required this.detalle,
    required this.etiquetaHero,
    required this.formas,
    required this.nombreBase,
    required this.idForma,
    required this.formaPendiente,
    required this.alElegirForma,
    required this.esShiny,
    required this.alCambiarShiny,
    required this.reintentoImagen,
    required this.idBase,
    required this.estadisticas,
  });

  final Pokemon pokemon;
  final PokemonDetail? detalle;
  final String etiquetaHero;
  final List<PokemonForm> formas;
  final String nombreBase;
  final int idForma;
  // true si se eligió una forma que todavía no se ha descargado
  final bool formaPendiente;
  final ValueChanged<int> alElegirForma;
  final bool esShiny;
  final ValueChanged<bool> alCambiarShiny;
  final int reintentoImagen;
  // Id del Pokémon del catálogo, el favorito es de este aunque se vea otra forma
  final int idBase;
  final List<PokemonStat> estadisticas;

  @override
  Widget build(BuildContext context) {
    // El shiny solo viene en el detalle, sin él no se ofrece el alternador
    final imagenShiny = detalle?.artworkShiny ?? detalle?.spriteShiny;
    final hayShiny = imagenShiny != null;
    final verShiny = esShiny && hayShiny;
    // La imagen oficial si existe, si no el sprite (RF-DET-01)
    final imagen = verShiny
        ? imagenShiny
        : (detalle?.artwork ?? pokemon.artworkUrl ?? pokemon.imageUrl);
    // Si el artwork no se puede cargar sin conexión, se usa el sprite, que ya vino con el catálogo
    final imagenAlternativa = verShiny
        ? detalle?.spriteShiny
        : (detalle?.sprite ?? pokemon.imageUrl);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Compartir carta de ${capitalizar(pokemon.name)}',
            icon: const Icon(Icons.share),
            // Si la forma elegida no se ha descargado, la carta saldría con datos de otra
            onPressed: formaPendiente
                ? null
                : () => showDialog<void>(
              context: context,
              builder: (_) => DialogoCompartir(
                pokemon: pokemon,
                estadisticas: estadisticas,
                imagen: imagen,
                imagenAlternativa: imagenAlternativa,
              ),
            ),
          ),
          BotonFavorito(pokemonId: idBase, nombre: capitalizar(nombreBase)),
          const IndicadorConexion(),
        ],
      ),
      // Con slivers, las secciones largas que vienen después se construyen solo cuando se ven
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 20, 16),
              child: CabeceraDetalle(
                pokemon: pokemon,
                imagen: imagen,
                etiquetaHero: etiquetaHero,
                esShiny: verShiny,
                alCambiarShiny: hayShiny ? alCambiarShiny : null,
                imagenAlternativa: imagenAlternativa,
                reintentoImagen: reintentoImagen,
              ),
            ),
          ),
          // Siempre está en la lista, así las secciones de abajo no cambian de posición
          SliverToBoxAdapter(
            child: SelectorFormas(
              formas: formas,
              nombreBase: nombreBase,
              idElegido: idForma,
              alElegir: alElegirForma,
            ),
          ),
          _SeccionesDetalle(
            pokemon: pokemon,
            detalle: detalle,
            estadisticas: estadisticas,
            formaPendiente: formaPendiente,
          ),
        ],
      ),
    );
  }
}

// Las secciones del detalle, una por pestaña
enum _Seccion {
  info('Info'),
  combate('Combate'),
  evolucion('Evolución');

  const _Seccion(this.etiqueta);

  final String etiqueta;
}

// Pestañas y contenido de la sección elegida
// La pestaña elegida solo importa a esta pantalla, por eso no necesita provider
class _SeccionesDetalle extends StatefulWidget {
  const _SeccionesDetalle({
    required this.pokemon,
    required this.detalle,
    required this.estadisticas,
    required this.formaPendiente,
  });

  final Pokemon pokemon;
  final PokemonDetail? detalle;
  final List<PokemonStat> estadisticas;
  final bool formaPendiente;

  @override
  State<_SeccionesDetalle> createState() => _SeccionesDetalleState();
}

class _SeccionesDetalleState extends State<_SeccionesDetalle> {
  _Seccion _seccion = _Seccion.info;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: PestanasSubrayadas(
              etiquetas: _Seccion.values.map((s) => s.etiqueta).toList(),
              elegida: _seccion.index,
              alElegir: (i) => setState(() => _seccion = _Seccion.values[i]),
            ),
          ),
        ),
        ..._contenido(),
      ],
    );
  }

  // Cada sección devuelve slivers, así la lista de movimientos solo construye lo que se ve
  List<Widget> _contenido() {
    final detalle = widget.detalle;
    const margen = EdgeInsets.fromLTRB(16, 0, 16, 24);

    // Si la forma elegida no está descargada no se muestran datos de otra forma
    if (widget.formaPendiente) {
      return const [
        SliverPadding(
          padding: margen,
          sliver: SliverToBoxAdapter(
            child: PanelDetalle(
              titulo: 'Forma',
              hijo: Text(
                'Esta forma todavía no se ha descargado, aparecerá cuando haya conexión',
              ),
            ),
          ),
        ),
      ];
    }

    return switch (_seccion) {
      _Seccion.info => [
        SliverPadding(
          padding: margen,
          sliver: SliverList.list(
            children: [
              PanelEstadisticas(estadisticas: widget.estadisticas),
              const SizedBox(height: 16),
              PanelHabilidades(detalle: detalle),
              const SizedBox(height: 16),
              const SizedBox(height: 16),
              PanelDatos(detalle: detalle),
              const SizedBox(height: 16),
              PanelUbicacion(
                generacion: widget.pokemon.generationId,
                detalle: detalle,
              ),
            ],
          ),
        ),
      ],
      _Seccion.combate => [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          sliver: SliverList.list(
            children: [
              PanelMatchups(
                tipos: widget.pokemon.types.map((t) => t.name).toList(),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: margen,
          sliver: detalle == null
              ? const SliverToBoxAdapter(
            child: PanelDetalle(
              titulo: 'Movimientos',
              hijo: Text(
                'El detalle todavía no se ha descargado, aparecerá cuando haya conexión',
              ),
            ),
          )
              : PanelMovimientos(
            key: ValueKey(detalle.id),
            movimientos: detalle.movimientos,
          ),
        ),
      ],
      _Seccion.evolucion => [
        SliverPadding(
          padding: margen,
          sliver: SliverList.list(children: [PanelEvolucion(detalle: detalle)]),
        ),
      ],
    };
  }
}