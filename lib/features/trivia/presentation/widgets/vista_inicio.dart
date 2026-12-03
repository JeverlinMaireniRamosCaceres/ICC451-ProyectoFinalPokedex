import 'package:flutter/material.dart';

import '../../../../core/theme/colores_tema.dart';
import '../../domain/entities/trivia_result.dart';
import '../../domain/entities/trivia_stats.dart';
import '../../domain/reglas_trivia.dart';
import '../textos_trivia.dart';

// Cuantas partidas del ranking se ven en la pantalla, el resto va en la hoja
const _filasVisibles = 3;

// Inicio de la trivia: boton jugar, ranking local y logros
class VistaInicio extends StatelessWidget {
  const VistaInicio({
    super.key,
    required this.textos,
    required this.ranking,
    required this.logros,
    required this.alJugar,
  });

  final TextosTrivia textos;
  final List<TriviaResult> ranking;
  final Set<TriviaAchievement> logros;
  final VoidCallback alJugar;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final colores = context.colores;

    // Scroll por si el texto del sistema esta al 200%
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            textos.descripcion,
            style: estilos.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            textos.reglas(
              ReglasTrivia.preguntasPorPartida,
              ReglasTrivia.segundosPorPregunta,
            ),
            style: estilos.bodyMedium?.copyWith(color: colores.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: alJugar,
            icon: const Icon(Icons.play_arrow),
            label: Text(textos.jugar),
          ),
          const SizedBox(height: 24),
          _Titulo(textos.ranking),
          if (ranking.isEmpty)
            Text(textos.sinPartidas, style: estilos.bodyMedium)
          else ...[
            // En pantalla solo las mejores, el resto se ve en la hoja
            ...ranking.take(_filasVisibles).toList().asMap().entries.map((e) {
              return _FilaRanking(
                posicion: e.key + 1,
                resultado: e.value,
                textos: textos,
              );
            }),
            // El boton solo aparece si hay partidas que no caben en pantalla
            if (ranking.length > _filasVisibles)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _abrirRankingCompleto(context),
                  child: Text(textos.verTodas(ranking.length)),
                ),
              ),
          ],
          const SizedBox(height: 24),
          _Titulo(textos.logros),
          ...TriviaAchievement.values.map((logro) {
            return _FilaLogro(
              logro: logro,
              desbloqueado: logros.contains(logro),
              textos: textos,
            );
          }),
        ],
      ),
    );
  }

  void _abrirRankingCompleto(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colores.surface,
      builder: (_) => _HojaRanking(ranking: ranking, textos: textos),
    );
  }
}

// Ranking completo en una hoja, con scroll propio para que crezca sin alargar la pantalla
class _HojaRanking extends StatelessWidget {
  const _HojaRanking({required this.ranking, required this.textos});

  final List<TriviaResult> ranking;
  final TextosTrivia textos;

  @override
  Widget build(BuildContext context) {
    // La hoja crece con la lista pero nunca pasa del 80% de la pantalla
    final altoMaximo = MediaQuery.sizeOf(context).height * 0.8;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: altoMaximo),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _Titulo(textos.ranking),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: ranking.length,
                itemBuilder: (_, i) => _FilaRanking(
                  posicion: i + 1,
                  resultado: ranking[i],
                  textos: textos,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          texto,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

// Caja con el estilo de la app: superficie, borde y esquinas casi rectas
BoxDecoration _caja(BuildContext context) {
  final colores = context.colores;

  return BoxDecoration(
    color: colores.surface,
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: colores.outline),
  );
}

class _FilaRanking extends StatelessWidget {
  const _FilaRanking({
    required this.posicion,
    required this.resultado,
    required this.textos,
  });

  final int posicion;
  final TriviaResult resultado;
  final TextosTrivia textos;

  // dd/mm/aaaa, igual en los dos idiomas, sin paquetes extra
  String _fecha(DateTime f) {
    final dia = f.day.toString().padLeft(2, '0');
    final mes = f.month.toString().padLeft(2, '0');
    return '$dia/$mes/${f.year}';
  }

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final colores = context.colores;

    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: _caja(context),
        child: Row(
          children: [
            Text(
              '#$posicion',
              style: estilos.titleMedium?.copyWith(
                color: colores.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(textos.aciertos(
                    resultado.correctAnswers,
                    ReglasTrivia.preguntasPorPartida,
                  )),
                  Text(
                    _fecha(resultado.playedAt),
                    style: estilos.bodySmall?.copyWith(
                      color: colores.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${resultado.score}',
              style: estilos.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaLogro extends StatelessWidget {
  const _FilaLogro({
    required this.logro,
    required this.desbloqueado,
    required this.textos,
  });

  final TriviaAchievement logro;
  final bool desbloqueado;
  final TextosTrivia textos;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final colores = context.colores;
    final color = desbloqueado ? colores.primary : colores.outline;

    // El estado va en icono y en texto, no solo en el color (RNF-ACC-05)
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: _caja(context),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                desbloqueado ? Icons.emoji_events : Icons.lock_outline,
                color: color,
                size: 32,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    textos.tituloLogro(logro),
                    style: estilos.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(textos.descripcionLogro(logro), style: estilos.bodyMedium),
                  Text(
                    desbloqueado ? textos.desbloqueado : textos.bloqueado,
                    style: estilos.bodySmall?.copyWith(color: color),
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