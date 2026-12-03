import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../../core/theme/colores_tema.dart';
import '../../../../../core/utils/compartir_imagen.dart';
import '../../../../../core/utils/texto.dart';
import '../../../domain/entities/pokemon.dart';
import '../../../domain/entities/pokemon_stat.dart';
import 'carta_pokemon.dart';

// Muestra la carta y la comparte como imagen cuando el usuario lo pide
class DialogoCompartir extends StatefulWidget {
  const DialogoCompartir({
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
  State<DialogoCompartir> createState() => _DialogoCompartirState();
}

class _DialogoCompartirState extends State<DialogoCompartir> {
  // Identifica el RepaintBoundary que se convierte en imagen
  final _clave = GlobalKey();
  bool _compartiendo = false;

  Future<void> _compartir() async {
    final contexto = _clave.currentContext;
    if (contexto == null) return;
    final limite = contexto.findRenderObject() as RenderRepaintBoundary;
    final nombre = capitalizar(widget.pokemon.name);

    setState(() => _compartiendo = true);
    try {
      await compartirImagen(
        limite: limite,
        nombreArchivo: 'carta_${widget.pokemon.name}',
        texto: 'Mi carta de $nombre en la Pokédex',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo compartir la carta')),
        );
      }
    } finally {
      if (mounted) setState(() => _compartiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.fondo,
      insetPadding: const EdgeInsets.all(16),
      // Scroll por si el texto del sistema está al 200%
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: _clave,
              child: CartaPokemon(
                pokemon: widget.pokemon,
                estadisticas: widget.estadisticas,
                imagen: widget.imagen,
                imagenAlternativa: widget.imagenAlternativa,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              // Wrap pasa los botones a otra línea si no caben con texto grande
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                  FilledButton.icon(
                    onPressed: _compartiendo ? null : _compartir,
                    icon: const Icon(Icons.share),
                    label: const Text('Compartir'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}