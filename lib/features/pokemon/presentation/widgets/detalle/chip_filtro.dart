import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';

// Chip para filtrar una lista, mas liviano que ChipOpcion
// Elegido: tinte rosa suave, borde rosa y check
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
    return FilterChip(
      label: Text(etiqueta),
      selected: activo,
      onSelected: (_) => alElegir(),
      showCheckmark: true,
      checkmarkColor: Paleta.texto,
      selectedColor: Paleta.rosa.withValues(alpha: 0.25),
      backgroundColor: Colors.transparent,
      side: BorderSide(color: activo ? Paleta.rosa : Paleta.borde),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: Paleta.texto),
    );
  }
}