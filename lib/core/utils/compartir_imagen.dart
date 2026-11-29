import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

// Convierte lo que dibuja un RepaintBoundary en un PNG y abre el menú de compartir
// pixelRatio 3 para que la imagen salga nítida en pantallas de alta densidad
Future<void> compartirImagen({
  required RenderRepaintBoundary limite,
  required String nombreArchivo,
  required String texto,
}) async {
  final imagen = await limite.toImage(pixelRatio: 3);
  final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
  imagen.dispose();
  if (datos == null) return;

  // El archivo va a la carpeta temporal, el sistema la limpia cuando necesita espacio
  final carpeta = await getTemporaryDirectory();
  final archivo = File('${carpeta.path}/$nombreArchivo.png');
  await archivo.writeAsBytes(datos.buffer.asUint8List());

  await SharePlus.instance.share(
    ShareParams(files: [XFile(archivo.path)], text: texto),
  );
}