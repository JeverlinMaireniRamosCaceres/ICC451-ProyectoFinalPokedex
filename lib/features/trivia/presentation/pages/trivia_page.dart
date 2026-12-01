import 'package:flutter/material.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/indicador_conexion.dart';
import '../../domain/entities/trivia_result.dart';
import '../../domain/entities/trivia_stats.dart';
import '../../domain/reglas_trivia.dart';
import '../providers/partida_notifier.dart';
import '../textos_trivia.dart';
import '../widgets/boton_idioma.dart';
import '../widgets/vista_inicio.dart';
import '../widgets/vista_pregunta.dart';
import '../widgets/vista_resultado.dart';

// Pantalla de la trivia, solo dibuja segun la fase que recibe
class TriviaPage extends StatelessWidget {
  const TriviaPage({
    super.key,
    required this.estado,
    required this.textos,
    required this.ranking,
    required this.logros,
    required this.alJugar,
    required this.alReintentar,
    required this.alElegir,
    required this.alSiguiente,
    required this.alVolver,
  });

  final EstadoPartida estado;
  final TextosTrivia textos;
  final List<TriviaResult> ranking;
  final Set<TriviaAchievement> logros;
  final VoidCallback alJugar;
  final VoidCallback alReintentar;
  final ValueChanged<String> alElegir;
  final VoidCallback alSiguiente;
  final VoidCallback alVolver;

  @override
  Widget build(BuildContext context) {
    final enPartida = estado.fase == FasePartida.jugando ||
        estado.fase == FasePartida.respondida;

    return Scaffold(
      appBar: AppBar(
        // Durante la partida se puede abandonar, no se guarda
        leading: enPartida
            ? IconButton(
          icon: const Icon(Icons.close),
          tooltip: textos.abandonar,
          onPressed: alVolver,
        )
            : null,
        title: Text(
          textos.titulo,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: const [BotonIdioma(), IndicadorConexion()],
      ),
      body: switch (estado.fase) {
        FasePartida.inicio => VistaInicio(
          textos: textos,
          ranking: ranking,
          logros: logros,
          alJugar: alJugar,
        ),
        FasePartida.preparando => Center(
          child: CircularProgressIndicator(semanticsLabel: textos.preparando),
        ),
        FasePartida.sinDatos => EmptyState(
          mensaje:
          '${textos.sinDatos}\n\n${textos.pokemonListos(estado.listos, ReglasTrivia.minimoPokemon)}',
          icono: Icons.cloud_download_outlined,
          textoAccion: textos.reintentar,
          alAccionar: alReintentar,
        ),
        FasePartida.jugando || FasePartida.respondida => VistaPregunta(
          estado: estado,
          textos: textos,
          alElegir: alElegir,
          alSiguiente: alSiguiente,
        ),
        FasePartida.terminada => VistaResultado(
          estado: estado,
          textos: textos,
          alJugarDeNuevo: alJugar,
          alVolver: alVolver,
        ),
      },
    );
  }
}