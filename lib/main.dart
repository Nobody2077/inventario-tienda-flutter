// Inventario Tienda: guía rápida de precios, colores y stock para vender.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'ajustes.dart';
import 'db.dart';
import 'demo.dart';
import 'estilo/vidrio.dart';
import 'pantallas/intro.dart';
import 'sonido.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BaseDatos.i.abrir();
  if (modoDemo) await sembrarDemo();
  await Ajustes.i.cargar();
  Sonido.preparar(); // sin await: carga en segundo plano

  // La licencia MIT de los sonidos aparece en Ajustes > Licencias.
  LicenseRegistry.addLicense(() async* {
    final texto =
        await rootBundle.loadString('assets/sonidos/LICENSE-button-sounds.txt');
    yield LicenseEntryWithLineBreaks(['Button Sounds (Josh Comeau)'], texto);
  });

  // La pantalla no se apaga mientras la app está abierta: la ves todo el día.
  WakelockPlus.enable();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const AppTienda());
}

class AppTienda extends StatelessWidget {
  const AppTienda({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Ajustes.i,
      builder: (context, _) => MaterialApp(
        title: 'Inventario Tienda',
        debugShowCheckedModeBanner: false,
        theme: temaVidrio(),
        // Tamaño de letra elegido en Ajustes (se suma al del sistema).
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final sistema = mq.textScaler.scale(1);
          return MediaQuery(
            data: mq.copyWith(
                textScaler: TextScaler.linear(sistema * Ajustes.i.escalaTexto)),
            child: child!,
          );
        },
        home: const Intro(),
      ),
    );
  }
}
