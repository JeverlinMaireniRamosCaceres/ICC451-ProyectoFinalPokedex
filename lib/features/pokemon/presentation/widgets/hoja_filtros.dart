import 'package:flutter/material.dart';

import '../../../../core/utils/texto.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../../domain/type_effectiveness.dart';
import 'detalle/chip_opcion.dart';
import 'detalle/juegos.dart';

// Hoja inferior para elegir tipo, generacion y orden del catalogo
// Lo elegido aqui es provisional, solo se aplica al tocar Aplicar
// Asi la lista de atras no se vuelve a consultar con cada toque
class HojaFiltros extends StatefulWidget {
  const HojaFiltros({
    super.key,
    required this.tipo,
    required this.generacion,
    required this.orden,
    required this.alAplicar,
  });

  final String? tipo;
  final int? generacion;
  final OrdenCatalogo orden;
  final void Function(String? tipo, int? generacion, OrdenCatalogo orden)
  alAplicar;

  @override
  State<HojaFiltros> createState() => _HojaFiltrosState();
}

class _HojaFiltrosState extends State<HojaFiltros> {
  late String? _tipo = widget.tipo;
  late int? _generacion = widget.generacion;
  late OrdenCatalogo _orden = widget.orden;

  // Vuelve a los valores de fabrica: sin filtros y por numero
  void _limpiar() {
    setState(() {
      _tipo = null;
      _generacion = null;
      _orden = OrdenCatalogo.numero;
    });
  }

  void _aplicar() {
    widget.alAplicar(_tipo, _generacion, _orden);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Scroll por si el texto del sistema esta al 200%
          // Los botones quedan fuera del scroll para que siempre se vean
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Filtros',
                      style: estilos.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Seccion(
                    titulo: 'Tipo',
                    chips: [
                      ChipOpcion(
                        etiqueta: 'Todos',
                        elegido: _tipo == null,
                        alElegir: () => setState(() => _tipo = null),
                      ),
                      // los 18 tipos salen de la tabla de efectividad
                      for (final t in tablaTipos.keys)
                        ChipOpcion(
                          etiqueta: capitalizar(t),
                          elegido: _tipo == t,
                          alElegir: () => setState(() => _tipo = t),
                        ),
                    ],
                  ),
                  _Seccion(
                    // Cada generacion corresponde a una region, asi se filtra por las dos
                    titulo: 'Generación y región',
                    chips: [
                      ChipOpcion(
                        etiqueta: 'Todas',
                        elegido: _generacion == null,
                        alElegir: () => setState(() => _generacion = null),
                      ),
                      for (var g = 1; g <= 9; g++)
                        ChipOpcion(
                          etiqueta: 'Gen $g · ${nombreRegion(g)}',
                          elegido: _generacion == g,
                          alElegir: () => setState(() => _generacion = g),
                        ),
                    ],
                  ),
                  _Seccion(
                    titulo: 'Ordenar por',
                    chips: [
                      ChipOpcion(
                        etiqueta: 'Número',
                        elegido: _orden == OrdenCatalogo.numero,
                        alElegir: () =>
                            setState(() => _orden = OrdenCatalogo.numero),
                      ),
                      ChipOpcion(
                        etiqueta: 'Nombre',
                        elegido: _orden == OrdenCatalogo.nombre,
                        alElegir: () =>
                            setState(() => _orden = OrdenCatalogo.nombre),
                      ),
                      ChipOpcion(
                        etiqueta: 'Total base',
                        elegido: _orden == OrdenCatalogo.total,
                        alElegir: () =>
                            setState(() => _orden = OrdenCatalogo.total),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _limpiar,
                    child: const Text('Limpiar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _aplicar,
                    child: const Text('Aplicar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Titulo de grupo con sus chips, que bajan de linea si no caben (RNF-ACC-04)
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.chips});

  final String titulo;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              titulo,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: chips),
        ],
      ),
    );
  }
}