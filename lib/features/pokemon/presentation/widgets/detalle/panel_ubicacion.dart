import 'package:flutter/material.dart';

import '../../../../../core/theme/colores_tema.dart';
import '../../../domain/entities/pokemon_detail.dart';
import 'juegos.dart';
import 'panel_datos.dart';
import 'panel_detalle.dart';

// Region de origen y juegos del Pokemon (RF-DET-10)
// La region sale de la generacion, que ya viene con el catalogo
// Los juegos salen de los movimientos guardados, cada uno trae su juego
// No hay consulta nueva: si el detalle esta guardado, se ve sin conexion
class PanelUbicacion extends StatelessWidget {
  const PanelUbicacion({
    super.key,
    required this.generacion,
    required this.detalle,
  });

  final int? generacion;
  final PokemonDetail? detalle;

  // Juegos sin repetir, del mas nuevo al mas viejo
  List<String> _juegos() {
    final d = detalle;
    if (d == null) return const [];
    return d.movimientos.map((m) => m.grupoVersion).toSet().toList()
      ..sort((a, b) => posicionJuego(a).compareTo(posicionJuego(b)));
  }

  // La lista puede tener muchos juegos, por eso se ve en una hoja inferior
  void _verJuegos(BuildContext context, List<String> juegos) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colores.surface,
      builder: (contexto) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Semantics(
              header: true,
              child: Text(
                'Juegos',
                style: Theme.of(contexto).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Juegos con movimientos registrados para este Pokémon',
              style: TextStyle(color: contexto.colores.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            for (final j in juegos)
              ListTile(
                leading: const ExcludeSemantics(
                  child: Icon(Icons.videogame_asset_outlined),
                ),
                title: Text(nombreJuego(j)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final region = nombreRegion(generacion);
    final juegos = _juegos();

    final String textoJuegos;
    if (detalle == null) {
      textoJuegos = 'Aparecerán cuando haya conexión';
    } else if (juegos.isEmpty) {
      textoJuegos = 'Sin información';
    } else {
      textoJuegos = '${juegos.length} juegos';
    }

    return PanelDetalle(
      titulo: 'Regiones y juegos',
      hijo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilaDato(
            etiqueta: 'Región de origen',
            valor: region == null
                ? 'Sin información'
                : '$region (generación $generacion)',
          ),
          FilaDato(etiqueta: 'Juegos', valor: textoJuegos),
          if (juegos.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => _verJuegos(context, juegos),
              icon: const Icon(Icons.videogame_asset_outlined),
              label: const Text('Ver juegos'),
            ),
        ],
      ),
    );
  }
}