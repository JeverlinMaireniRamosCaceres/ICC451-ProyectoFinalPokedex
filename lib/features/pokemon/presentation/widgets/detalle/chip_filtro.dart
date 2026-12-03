import 'package:flutter/material.dart';

import '../../../../../core/theme/colores_tema.dart';

// Chip para filtrar una lista, mas liviano que ChipOpcion
// Elegido: tinte suave del color principal, borde y check
// Sin elegir: solo borde, sin relleno
// Asi no se confunde con los chips rellenos de las formas
class ChipFiltro extends StatelessWidget {
  const ChipFiltro({
    super.key,
    required this.etiqueta,
    required this.activo,
    required this.alElegir,
  });

  final String etiqueta;
  final bool activo;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;

    return FilterChip(
      label: Text(etiqueta),
      selected: activo,
      onSelected: (_) => alElegir(),
      showCheckmark: true,
      checkmarkColor: colores.onSurface,
      selectedColor: colores.primary.withValues(alpha: 0.25),
      backgroundColor: Colors.transparent,
      side: BorderSide(color: activo ? colores.primary : colores.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: colores.onSurface,
      ),
    );
  }
}