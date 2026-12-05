// Respaldo: empaqueta la base SQLite y todas las fotos en un .zip y abre
// el menú "Compartir" de Android (Drive, WhatsApp a ti mismo, Archivos…).
// Si la tablet se pierde o se borra la app, con ese .zip no pierdes nada.

import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'db.dart';
import 'estilo/vidrio.dart';

Future<void> exportarRespaldo(BuildContext context) async {
  try {
    aviso(context, 'Preparando respaldo…');
    final tmp = await getTemporaryDirectory();
    final fecha = DateTime.now();
    String dos(int n) => n.toString().padLeft(2, '0');
    final nombre =
        'respaldo_tienda_${fecha.year}-${dos(fecha.month)}-${dos(fecha.day)}_${dos(fecha.hour)}${dos(fecha.minute)}.zip';
    final destino = p.join(tmp.path, nombre);

    // Cerramos la base para que el archivo quede completo en disco y la
    // volvemos a abrir al terminar.
    await BaseDatos.i.cerrar();
    final zip = ZipFileEncoder()..create(destino);
    await zip.addFile(File(BaseDatos.i.rutaDb), 'tienda.db');
    await zip.addDirectory(BaseDatos.i.carpetaFotos, includeDirName: true);
    await zip.close();
    await BaseDatos.i.abrir();

    await SharePlus.instance.share(ShareParams(
      files: [XFile(destino)],
      subject: 'Respaldo de la tienda',
    ));
  } catch (e) {
    await BaseDatos.i.abrir().catchError((_) {});
    if (context.mounted) aviso(context, 'No se pudo crear el respaldo: $e');
  }
}
