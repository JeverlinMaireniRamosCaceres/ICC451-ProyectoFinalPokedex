import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/texto.dart';
import '../../../../core/widgets/imagen_cacheada.dart';
import '../../domain/entities/trivia_pokemon.dart';
import '../textos_trivia.dart';

// Sprite pintado de negro mientras se adivina, con sus colores al responder
// El sprite ya esta en la cache, por eso se ve sin conexion
class SiluetaPokemon extends StatelessWidget {
  const SiluetaPokemon({
    super.key,
    required this.pokemon,
    required this.revelado,
    required this.textos,
  });

  final TriviaPokemon pokemon;
  final bool revelado;
  final TextosTrivia textos;

  @override
  Widget build(BuildContext context) {
    final sinAnimaciones = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, limites) {
        final tamano = min(limites.maxWidth * 0.6, 220.0);

        final imagen = ImagenCacheada(
          url: pokemon.imageUrl,
          size: tamano,
          // Sin suavizado, para que el sprite agrandado se vea pixelado
          filterQuality: FilterQuality.none,
          // Mientras se adivina no se lee el nombre, seria hacer trampa
          semanticLabel: revelado ? nombreLegible(pokemon.name) : textos.silueta,
        );

        return Container(
          padding: const EdgeInsets.all(16),
          // Fondo lila claro: la silueta negra tiene contraste de 7:1 sobre el
          decoration: BoxDecoration(
            color: Paleta.borde,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Paleta.rosa, width: 2),
            boxShadow: const [
              BoxShadow(color: Paleta.rosa, offset: Offset(4, 4)),
            ],
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: sinAnimaciones
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              child: revelado
                  ? KeyedSubtree(
                key: ValueKey('color-${pokemon.id}'),
                child: imagen,
              )
                  : ColorFiltered(
                key: ValueKey('silueta-${pokemon.id}'),
                // srcIn pinta de negro solo donde la imagen no es transparente
                colorFilter: const ColorFilter.mode(
                  Colors.black,
                  BlendMode.srcIn,
                ),
                child: imagen,
              ),
            ),
          ),
        );
      },
    );
  }
}