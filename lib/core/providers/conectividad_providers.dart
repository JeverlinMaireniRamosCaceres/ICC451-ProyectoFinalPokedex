import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/connectivity_monitor.dart';
import '../network/connectivity_status.dart';

// Monitor de conectividad, uno solo para toda la app
// Vive en core porque lo usan el catalogo, el detalle, los favoritos y la trivia
final connectivityMonitorProvider = Provider<ConnectivityMonitor>((ref) {
  final monitor = ConnectivityMonitor();

  monitor.iniciar();

  ref.onDispose(monitor.dispose);

  return monitor;
});

// Hay conexión útil si la API responde, aunque se esté sincronizando
bool _hayConexion(ConnectivityStatus estado) {
  return estado == ConnectivityStatus.conectado ||
      estado == ConnectivityStatus.sincronizando;
}

// Cuenta las veces que volvió la conexión con la API
// Quien lo observa se vuelve a ejecutar cuando sube el número
// Sirve para reintentar lo que falló sin conexión, como el detalle, las imágenes
// y la precarga de la trivia
class ConexionRecuperadaNotifier extends Notifier<int> {
  @override
  int build() {
    final monitor = ref.watch(connectivityMonitorProvider);
    var habiaConexion = _hayConexion(monitor.estadoActual);

    // Solo cuenta el paso de sin conexión a con conexión
    // El cambio entre conectado y sincronizando no es una recuperación
    final suscripcion = monitor.flujoEstado.listen((estado) {
      final hayConexion = _hayConexion(estado);
      if (hayConexion && !habiaConexion) state = state + 1;
      habiaConexion = hayConexion;
    });
    ref.onDispose(suscripcion.cancel);

    return 0;
  }
}

final conexionRecuperadaProvider =
NotifierProvider<ConexionRecuperadaNotifier, int>(
  ConexionRecuperadaNotifier.new,
);