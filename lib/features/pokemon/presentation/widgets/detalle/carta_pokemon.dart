import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/texto.dart';
import '../../../../../core/widgets/imagen_cacheada.dart';
import '../../../../../core/widgets/sakura.dart';
import '../../../domain/entities/pokemon.dart';
import '../../../domain/entities/pokemon_stat.dart';
import '../chip_tipo.dart';
import '../type_colors.dart';
import 'panel_estadisticas.dart';

// La Pokémon Card que se comparte como imagen (RF-COM-01)
// Es una imagen de diseño fijo, no cambia con la escala de texto del teléfono
// para que todos compartan la misma carta
class CartaPokemon extends StatelessWidget {
  const CartaPokemon({
    super.key,
    required this.pokemon,
    required this.estadisticas,
    required this.imagen,
    this.imagenAlternativa,
  });

  final Pokemon pokemon;
  final List<PokemonStat> estadisticas;
  final String? imagen;
  final String? imagenAlternativa;

  @override
  Widget build(BuildContext context) {
    final nombre = capitalizar(pokemon.name);
    final numero = '#${pokemon.nationalDexNumber.toString().padLeft(4, '0')}';
    final total = estadisticas.fold<int>(0, (suma, s) => suma + s.baseStat);
    final colorBorde = pokemon.types.isEmpty
        ? Paleta.borde
        : colorBordeTipo(colorDeTipo(pokemon.types.first.name));

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      // El fondo opaco y el margen dejan espacio a la sombra, que sobresale de la carta
      // y no se vería porque la captura solo toma el área de esta caja
      child: Container(
        width: 320,
        color: Paleta.fondo,
        padding: const EdgeInsets.fromLTRB(16, 16, 20, 20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Paleta.superficie,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: colorBorde, width: 3),
            boxShadow: [
              BoxShadow(color: colorBorde, offset: const Offset(4, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    numero,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Paleta.textoSecundario,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Pokédex',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Paleta.textoSecundario,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const RamoSakura(escala: 0.5),
                ],
              ),
              Center(
                child: ImagenCacheada(
                  url: imagen,
                  urlAlternativa: imagenAlternativa,
                  size: 200,
                  semanticLabel: nombre,
                  iconoRespaldo: Icons.catching_pokemon,
                ),
              ),
              // El nombre se achica si es largo, para que quepa completo
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  nombre,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Paleta.texto,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final t in pokemon.types)
                    ChipTipo(
                      etiqueta: capitalizar(t.name),
                      color: colorDeTipo(t.name),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              for (final s in estadisticas) _FilaCarta(estadistica: s),
              const Divider(color: Paleta.borde, height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    '$total',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Una estadística en la carta, el valor va en texto además de la barra
class _FilaCarta extends StatelessWidget {
  const _FilaCarta({required this.estadistica});

  final PokemonStat estadistica;

  @override
  Widget build(BuildContext context) {
    final etiqueta =
        nombresEstadisticas[estadistica.name] ?? capitalizar(estadistica.name);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Text(etiqueta, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: LinearProgressIndicator(
              // 255 es el valor base más alto posible
              value: (estadistica.baseStat / 255).clamp(0.0, 1.0),
              minHeight: 8,
              color: Paleta.rosa,
              backgroundColor: Paleta.fondo,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '${estadistica.baseStat}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}