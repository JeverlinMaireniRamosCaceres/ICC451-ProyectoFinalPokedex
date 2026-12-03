import 'package:flutter/material.dart';

import '../../../../../core/theme/colores_tema.dart';

// Una opcion del control segmentado
class OpcionSegmento<T> {
  const OpcionSegmento({required this.valor, required this.etiqueta, this.icono});

  final T valor;
  final String etiqueta;
  final IconData? icono;
}

// Control de partes pegadas para elegir una de pocas opciones (2 o 3)
// Se usa cuando las opciones son excluyentes y se quieren ver juntas,
// como Normal / Shiny o el orden de los movimientos
// Es el SegmentedButton de Material, asi ya trae semantica y foco
// La opcion elegida lleva un check ademas del color (RNF-ACC-05)
class SelectorSegmentado<T> extends StatelessWidget {
  const SelectorSegmentado({
    super.key,
    required this.opciones,
    required this.elegido,
    required this.alElegir,
  });

  final List<OpcionSegmento<T>> opciones;
  final T elegido;
  final ValueChanged<T> alElegir;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;
    return SegmentedButton<T>(
      segments: [
        for (final o in opciones)
          ButtonSegment<T>(
            value: o.valor,
            label: Text(o.etiqueta),
            icon: o.icono == null ? null : Icon(o.icono),
          ),
      ],
      selected: {elegido},
      // Siempre hay una opcion elegida, por eso no se permite quedar vacio
      onSelectionChanged: (seleccion) => alElegir(seleccion.first),
      style: SegmentedButton.styleFrom(
        backgroundColor: colores.surface,
        foregroundColor: colores.onSurface,
        selectedBackgroundColor: colores.primary,
        selectedForegroundColor: colores.onPrimary,
        side: BorderSide(color: colores.outline, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}