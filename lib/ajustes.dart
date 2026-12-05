// Preferencias de la app, guardadas en la tabla `ajustes` de SQLite.
// Es un ChangeNotifier: cuando cambias algo, las pantallas que lo escuchan
// se redibujan solas (por ejemplo, el tamaño de letra).

import 'package:flutter/foundation.dart';

import 'db.dart';

class Ajustes extends ChangeNotifier {
  Ajustes._();
  static final Ajustes i = Ajustes._();

  bool sonidos = true;
  double volumen = 0.6; // 0 a 1
  double escalaTexto = 1.0; // 1.0 normal, 1.15 grande, 1.3 muy grande
  bool animaciones = true;

  Future<void> cargar() async {
    final m = await BaseDatos.i.leerAjustes();
    sonidos = (m['sonidos'] ?? 'si') == 'si';
    volumen = (double.tryParse(m['volumen'] ?? '') ?? 0.6).clamp(0.0, 1.0);
    escalaTexto =
        (double.tryParse(m['escalaTexto'] ?? '') ?? 1.0).clamp(1.0, 1.3);
    animaciones = (m['animaciones'] ?? 'si') == 'si';
    notifyListeners();
  }

  Future<void> cambiarSonidos(bool v) => _guardar(() => sonidos = v,
      'sonidos', v ? 'si' : 'no');
  Future<void> cambiarVolumen(double v) => _guardar(
      () => volumen = v.clamp(0.0, 1.0), 'volumen', v.toStringAsFixed(2));
  Future<void> cambiarEscala(double v) => _guardar(
      () => escalaTexto = v.clamp(1.0, 1.3), 'escalaTexto', '$v');
  Future<void> cambiarAnimaciones(bool v) => _guardar(
      () => animaciones = v, 'animaciones', v ? 'si' : 'no');

  Future<void> _guardar(VoidCallback cambio, String clave, String valor) async {
    cambio();
    notifyListeners();
    await BaseDatos.i.guardarAjuste(clave, valor);
  }
}
