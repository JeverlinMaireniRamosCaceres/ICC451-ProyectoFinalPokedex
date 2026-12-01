import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/reglas_trivia.dart';
import '../providers/partida_notifier.dart';
import '../textos_trivia.dart';

// Fin de la partida: puntaje, aciertos y logros nuevos
class VistaResultado extends StatelessWidget {
  const VistaResultado({
    super.key,
    required this.estado,
    required this.textos,
    required this.alJugarDeNuevo,
    required this.alVolver,
  });

  final EstadoPartida estado;
  final TextosTrivia textos;
  final VoidCallback alJugarDeNuevo;
  final VoidCallback alVolver;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(
              child: Icon(Icons.emoji_events, size: 64, color: Paleta.rosa),
            ),
            const SizedBox(height: 8),
            Text(
              textos.partidaTerminada,
              textAlign: TextAlign.center,
              style: estilos.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            Text(textos.puntajeFinal, style: estilos.bodyLarge),
            Text(
              '${estado.puntaje}',
              style: estilos.displaySmall?.copyWith(
                color: Paleta.rosa,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              textos.aciertos(estado.aciertos, ReglasTrivia.preguntasPorPartida),
              style: estilos.titleMedium,
            ),
            // Los logros llegan cuando termina el guardado, el liveRegion los anuncia
            Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  if (estado.logrosNuevos.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      textos.logroDesbloqueado,
                      style: estilos.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    ...estado.logrosNuevos.map((logro) {
                      return Text(textos.tituloLogro(logro), textAlign: TextAlign.center);
                    }),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton(
                  onPressed: alJugarDeNuevo,
                  child: Text(textos.jugarDeNuevo),
                ),
                OutlinedButton(onPressed: alVolver, child: Text(textos.volver)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}