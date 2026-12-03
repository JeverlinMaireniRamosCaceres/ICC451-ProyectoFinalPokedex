import 'package:flutter/material.dart';

import '../../../../core/theme/colores_tema.dart';
import '../../../../core/utils/texto.dart';
import '../../domain/reglas_trivia.dart';
import '../providers/partida_notifier.dart';
import '../textos_trivia.dart';
import 'silueta_pokemon.dart';

// Una pregunta: puntos, numero, tiempo, silueta y las 4 opciones
class VistaPregunta extends StatelessWidget {
  const VistaPregunta({
    super.key,
    required this.estado,
    required this.textos,
    required this.alElegir,
    required this.alSiguiente,
  });

  final EstadoPartida estado;
  final TextosTrivia textos;
  final ValueChanged<String> alElegir;
  final VoidCallback alSiguiente;

  @override
  Widget build(BuildContext context) {
    final pregunta = estado.pregunta!;
    final respondida = estado.fase == FasePartida.respondida;
    final estilos = Theme.of(context).textTheme;

    // Scroll por si el texto del sistema esta al 200%
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Dato(
                icono: Icons.emoji_events_outlined,
                etiqueta: textos.puntos,
                valor: '${estado.puntaje}',
              ),
              _Dato(
                icono: Icons.flag_outlined,
                etiqueta: textos.pregunta,
                valor: '${estado.numero} / ${ReglasTrivia.preguntasPorPartida}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _BarraTiempo(segundos: estado.segundos, textos: textos),
          const SizedBox(height: 16),
          SiluetaPokemon(
            pokemon: pregunta.pokemon,
            revelado: respondida,
            textos: textos,
          ),
          const SizedBox(height: 16),
          Text(
            textos.quienEs,
            textAlign: TextAlign.center,
            style: estilos.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          _Opciones(
            opciones: pregunta.options,
            correcta: pregunta.pokemon.name,
            elegida: estado.elegida,
            respondida: respondida,
            textos: textos,
            alElegir: alElegir,
          ),
          if (respondida) ...[
            const SizedBox(height: 16),
            _Retroalimentacion(estado: estado, textos: textos),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: alSiguiente,
              child: Text(estado.esUltima ? textos.verResultado : textos.siguiente),
            ),
          ],
        ],
      ),
    );
  }
}

// Caja pequeña con un dato de la partida, como en el mockup
class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.etiqueta, required this.valor});

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final estilos = Theme.of(context).textTheme;
    final colores = context.colores;

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colores.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: colores.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Icon(icono, color: colores.primary)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: estilos.bodySmall),
                Text(
                  valor,
                  style: estilos.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Barra del tiempo con el numero al lado, asi no depende solo del color
class _BarraTiempo extends StatelessWidget {
  const _BarraTiempo({required this.segundos, required this.textos});

  final int segundos;
  final TextosTrivia textos;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;
    // En los ultimos 5 segundos cambia a rojo, pero el numero sigue visible
    final color = segundos <= 5 ? colores.error : colores.primary;

    return Semantics(
      label: textos.segundosRestantes(segundos),
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: segundos / ReglasTrivia.segundosPorPregunta,
                minHeight: 8,
                color: color,
                backgroundColor: colores.surface,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$segundos s', style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Opciones extends StatelessWidget {
  const _Opciones({
    required this.opciones,
    required this.correcta,
    required this.elegida,
    required this.respondida,
    required this.textos,
    required this.alElegir,
  });

  final List<String> opciones;
  final String correcta;
  final String? elegida;
  final bool respondida;
  final TextosTrivia textos;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) {
    // 2 columnas como en el mockup, 1 si el texto esta muy grande
    final textoGrande = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final columnas = textoGrande ? 1 : 2;

    return LayoutBuilder(
      builder: (context, limites) {
        final ancho = (limites.maxWidth - 8 * (columnas - 1)) / columnas;

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: opciones.map((opcion) {
            return SizedBox(width: ancho, child: _boton(context, opcion));
          }).toList(),
        );
      },
    );
  }

  Widget _boton(BuildContext context, String opcion) {
    final colores = context.colores;
    final texto = Text(nombreLegible(opcion), textAlign: TextAlign.center);

    if (!respondida) {
      return OutlinedButton(onPressed: () => alElegir(opcion), child: texto);
    }

    // Ya respondida: la correcta y la elegida llevan icono, no solo color (RNF-ACC-05)
    if (opcion == correcta) {
      return FilledButton.icon(
        onPressed: null,
        style: FilledButton.styleFrom(
          disabledBackgroundColor: colores.primary,
          disabledForegroundColor: colores.onPrimary,
        ),
        icon: Icon(Icons.check_circle, semanticLabel: textos.correcto),
        label: texto,
      );
    }
    if (opcion == elegida) {
      return OutlinedButton.icon(
        onPressed: null,
        style: OutlinedButton.styleFrom(
          disabledForegroundColor: colores.error,
          side: BorderSide(color: colores.error, width: 2),
        ),
        icon: Icon(Icons.cancel, semanticLabel: textos.incorrecto),
        label: texto,
      );
    }
    return OutlinedButton(onPressed: null, child: texto);
  }
}

// Mensaje despues de responder, TalkBack lo anuncia solo por el liveRegion
class _Retroalimentacion extends StatelessWidget {
  const _Retroalimentacion({required this.estado, required this.textos});

  final EstadoPartida estado;
  final TextosTrivia textos;

  @override
  Widget build(BuildContext context) {
    final colores = context.colores;
    final IconData icono;
    final String mensaje;
    final Color color;

    if (estado.acerto) {
      icono = Icons.check_circle;
      mensaje = textos.correcto;
      color = colores.primary;
    } else if (estado.elegida == null) {
      icono = Icons.timer_off;
      mensaje = textos.tiempoAgotado;
      color = colores.error;
    } else {
      icono = Icons.cancel;
      mensaje = textos.incorrecto;
      color = colores.error;
    }

    return Semantics(
      liveRegion: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          ExcludeSemantics(child: Icon(icono, color: color)),
          Text(
            mensaje,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          if (!estado.acerto)
            Text(textos.laRespuestaEra(nombreLegible(estado.pregunta!.pokemon.name))),
        ],
      ),
    );
  }
}