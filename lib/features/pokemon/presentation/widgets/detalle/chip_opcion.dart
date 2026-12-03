import 'package:flutter/material.dart';

import '../../../../../core/theme/colores_tema.dart';

// Chip relleno para elegir una opcion entre varias, lo usan las formas del detalle
// y los selectores de la hoja de filtros del catalogo
// El icono es opcional, las formas lo llevan para distinguirse de los demas
class ChipOpcion extends StatelessWidget {
  const ChipOpcion({
    super.key,
    required this.etiqueta,
    required this.elegido,
    required this.alElegir,
    this.icono,
  });

  final String etiqueta;
  final bool elegido;
  final VoidCallback alElegir;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;

    return ChoiceChip(
      avatar: icono == null
          ? null
          : Icon(
        icono,
        size: 18,
        color: elegido ? colores.onPrimary : colores.primary,
      ),
      label: Text(etiqueta),
      selected: elegido,
      onSelected: (_) => alElegir(),
      showCheckmark: false,
      selectedColor: colores.primary,
      backgroundColor: colores.surface,
      side: BorderSide(color: colores.outline, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: elegido ? colores.onPrimary : colores.onSurface,
      ),
    );
  }
}