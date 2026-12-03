import 'package:flutter/material.dart';

import '../../../../../core/theme/colores_tema.dart';

// Pestañas de texto con una linea debajo, para cambiar de seccion en el detalle
// Son las unicas que se ven asi, los demas selectores usan chips o el control segmentado
// Elegida: linea rosa gruesa, negrita y color rosa, sin depender solo del color (RNF-ACC-05)
class PestanasSubrayadas extends StatelessWidget {
  const PestanasSubrayadas({
    super.key,
    required this.etiquetas,
    required this.elegida,
    required this.alElegir,
  });

  final List<String> etiquetas;
  // Posicion de la pestaña elegida
  final int elegida;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    // Expanded reparte el ancho en partes iguales
    return Row(
      children: [
        for (var i = 0; i < etiquetas.length; i++)
          Expanded(
            child: _Pestana(
              etiqueta: etiquetas[i],
              elegida: i == elegida,
              alTocar: () => alElegir(i),
            ),
          ),
      ],
    );
  }
}

class _Pestana extends StatelessWidget {
  const _Pestana({
    required this.etiqueta,
    required this.elegida,
    required this.alTocar,
  });

  final String etiqueta;
  final bool elegida;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;
    return Semantics(
      button: true,
      selected: elegida,
      child: InkWell(
        onTap: alTocar,
        child: Container(
          // 48 dp de alto como minimo para el toque (RNF-ACC-03)
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          // La elegida tiene una linea de 4 y las demas de 1 mas 3 de relleno,
          // asi el texto no salta de lugar al cambiar de pestaña
          padding: EdgeInsets.only(left: 4, right: 4, bottom: elegida ? 0 : 3),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: elegida ? colores.primary : colores.outline,
                width: elegida ? 4 : 1,
              ),
            ),
          ),
          // FittedBox achica el texto para que quepa completo al 200% (RNF-ACC-04)
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              etiqueta,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16,
                fontWeight: elegida ? FontWeight.w800 : FontWeight.w500,
                color: elegida ? colores.primary : colores.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}