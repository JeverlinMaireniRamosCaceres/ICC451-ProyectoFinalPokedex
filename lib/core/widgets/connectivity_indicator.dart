import 'package:flutter/material.dart';

import '../network/connectivity_monitor.dart';
import '../network/connectivity_status.dart';

/// Muestra el estado de la conexion con texto, iconos y color
/// Debajo muestra de donde vienen los datos y cuando se actualizaron (IND-04)
/// Escucha el stream del monitor y vuelve a dibujarlo cada vez que el estado cambia
class ConnectivityIndicator extends StatelessWidget {
  const ConnectivityIndicator({
    super.key,
    required this.monitor,
    this.ultimaActualizacion,
  });

  final ConnectivityMonitor monitor;

  // ultima sincronizacion exitosa, null si nunca se ha sincronizado
  final DateTime? ultimaActualizacion;

  @override
  Widget build(BuildContext context) {

    // StreamBuilder escucha el Stream del monitor y vuelve a dibujar
    // el indicador cada vez que llega un estado nuevo
    // initialData muestra el estado actual mientras llega el primero
    return StreamBuilder<ConnectivityStatus>(
      stream: monitor.flujoEstado,
      initialData: monitor.estadoActual,
      builder: (context, snapshot) {
        final estado = snapshot.data ?? ConnectivityStatus.sinConexion;

        late final String mensaje;
        late final IconData icono;
        late final Color color;

        // Cada estado tiene un texto, un color y un icono, para que se entienda mejor
        // y no dependa solo del color
        switch (estado) {
          case ConnectivityStatus.conectado:
            mensaje = 'Conectado';
            icono = Icons.wifi;
            color = Colors.green.shade300;

          case ConnectivityStatus.sinConexion:
            mensaje = 'Sin conexión';
            icono = Icons.wifi_off;
            color = Colors.red.shade300;

          case ConnectivityStatus.servicioNoDisponible:
            mensaje = 'Servicio no disponible';
            icono = Icons.cloud_off;
            color = Colors.orange.shade300;

          case ConnectivityStatus.sincronizando:
            mensaje = 'Sincronizando';
            icono = Icons.sync;
            color = Colors.blue.shade300;
        }

        // Con la API disponible los datos se estan actualizando desde PokeAPI
        // Sin ella, lo que se ve es lo guardado en la base local
        final hayApi = estado == ConnectivityStatus.conectado ||
            estado == ConnectivityStatus.sincronizando;
        final procedencia = hayApi ? 'Datos remotos' : 'Datos locales';
        final vigencia = ultimaActualizacion == null
            ? 'sin sincronizar'
            : _formatearHora(ultimaActualizacion!);

        return Semantics(
          label: 'Estado de conexión: $mensaje. $procedencia, actualizado $vigencia',
          // El lector de pantalla lee el cambio de estado sin que el usuario toque nada
          liveRegion: true,
          // Evita que el lector de pantalla lea también el texto de adentro
          excludeSemantics: true,
          // Con texto grande el indicador se achica para caber en la barra (RNF-ACC-04)
          // Con texto normal no cambia nada, porque ya cabe
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.55,
              maxHeight: kToolbarHeight,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icono, color: color, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        mensaje,
                        style: TextStyle(color: color, fontSize: 12),
                      ),
                    ],
                  ),
                  Text(
                    '$procedencia · $vigencia',
                    style: TextStyle(color: color, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Muestra solo la hora si es de hoy, y el dia y la hora si es de otro dia
String _formatearHora(DateTime fecha) {
  String dosDigitos(int n) => n.toString().padLeft(2, '0');
  final hora = '${dosDigitos(fecha.hour)}:${dosDigitos(fecha.minute)}';
  final ahora = DateTime.now();
  final esHoy = fecha.year == ahora.year &&
      fecha.month == ahora.month &&
      fecha.day == ahora.day;
  return esHoy ? hora : '${dosDigitos(fecha.day)}/${dosDigitos(fecha.month)} $hora';
}