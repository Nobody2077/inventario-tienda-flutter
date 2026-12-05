// Sonidos de botones: muestras de "Button Sounds" de Josh Comeau
// (licencia MIT, ver assets/sonidos/LICENSE-button-sounds.txt).
// Cada sonido es un archivo .ogg cortito (5-8 KB) recortado del original.
//
// AudioPool deja varios reproductores listos de antemano: así el sonido sale
// al instante aunque toques muchas veces seguidas.

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'ajustes.dart';

enum Son { toque, sumar, vender, guardar, borrar, activar }

class Sonido {
  Sonido._();
  static final Map<Son, AudioPool> _pools = {};
  static bool _listo = false;

  // Volumen relativo de cada sonido (el "toque" es el más frecuente: suave).
  static const _volumenBase = {
    Son.toque: 0.9,
    Son.sumar: 0.7,
    Son.vender: 0.8,
    Son.guardar: 0.8,
    Son.borrar: 0.8,
    Son.activar: 0.6,
  };

  static Future<void> preparar() async {
    try {
      // mixWithOthers: no interrumpe la música si hay algo sonando.
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build());
      for (final s in Son.values) {
        _pools[s] = await AudioPool.createFromAsset(
          path: 'sonidos/${s.name}.ogg',
          minPlayers: 1,
          maxPlayers: 3,
        );
      }
      _listo = true;
    } catch (e) {
      // Sin sonido la app sigue funcionando igual.
      debugPrint('Sonidos no disponibles: $e');
    }
  }

  static void tocar(Son s) {
    final a = Ajustes.i;
    if (!_listo || !a.sonidos || a.volumen <= 0) return;
    _pools[s]?.start(volume: a.volumen * (_volumenBase[s] ?? 1));
  }
}
