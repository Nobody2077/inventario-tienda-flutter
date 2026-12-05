// Datos de ejemplo para capturas y pruebas en el emulador.
// Solo se activa compilando con:  --dart-define=DEMO=true
// La app real (sin esa bandera) arranca vacía y nunca ejecuta esto.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'catalogo.dart';
import 'db.dart';

const modoDemo = bool.fromEnvironment('DEMO');

Future<void> sembrarDemo() async {
  final cats = await BaseDatos.i.categorias();
  if ((await BaseDatos.i.prendas(cats)).isNotEmpty) return;
  int cat(String n) => cats.firstWhere((c) => c.nombre == n).id;

  final ejemplos = <(String, String, List<String>, double, List<String>, List<String>, String, IconData)>[
    ('Falda plisada larga', 'Faldas cristianas', ['Señora'], 120, ['Azul marino', 'Negro', 'Guindo'], ['S', 'M', 'L', 'XL'], 'Tela gruesa. Precio mínimo 110.', PhosphorIconsFill.dress),
    ('Chompa navideña con reno', 'Chompas', ['Niña', 'Niño'], 85, ['Rojo', 'Verde'], ['4', '6', '8', '10', '12'], 'Para Navidad.', PhosphorIconsFill.shirtFolded),
    ('Chamarra acolchada', 'Chamarras', ['Señor'], 260, ['Negro', 'Azul marino', 'Verde oliva'], ['M', 'L', 'XL', 'XXL'], 'Impermeable, con capucha.', PhosphorIconsFill.hoodie),
    ('Camisa formal manga larga', 'Camisas', ['Señor'], 95, ['Blanco', 'Celeste'], ['S', 'M', 'L', 'XL'], '', PhosphorIconsFill.shirtFolded),
    ('Corbata de seda', 'Corbatas', ['Señor'], 45, ['Guindo', 'Azul', 'Negro'], ['Única'], 'Viene con caja de regalo.', PhosphorIconsFill.tag),
    ('Vestido de fiesta', 'Vestidos', ['Niña'], 150, ['Rosado', 'Blanco', 'Lila'], ['4', '6', '8', '10'], 'Con tul.', PhosphorIconsFill.dress),
    ('Blusa de encaje', 'Blusas', ['Señora'], 70, ['Blanco', 'Crema', 'Negro'], ['S', 'M', 'L'], '', PhosphorIconsFill.coatHanger),
    ('Pantalón de vestir', 'Pantalones', ['Señor'], 140, ['Negro', 'Gris', 'Café'], ['30', '32', '34', '36'], '', PhosphorIconsFill.pants),
    ('Polera estampada', 'Poleras', ['Niño'], 40, ['Azul', 'Rojo', 'Estampado'], ['6', '8', '10'], '', PhosphorIconsFill.tShirt),
    ('Falda corta de jean', 'Faldas', ['Señora', 'Niña'], 75, ['Celeste', 'Azul'], ['8', '10', 'S', 'M'], '', PhosphorIconsFill.dress),
    ('Pijama polar', 'Pijamas', ['Niña', 'Niño'], 65, ['Lila', 'Celeste', 'Rosado'], ['2', '4', '6'], 'Muy pedida en invierno.', PhosphorIconsFill.moonStars),
    ('Chompa cuello alto', 'Chompas', ['Señora'], 110, ['Beige', 'Gris', 'Negro', 'Guindo'], ['S', 'M', 'L'], '', PhosphorIconsFill.shirtFolded),
  ];

  var semilla = 7;
  int azar(int max) {
    semilla = (semilla * 1103515245 + 12345) & 0x7fffffff;
    return semilla % max;
  }

  for (final e in ejemplos.reversed) {
    final foto = await _fotoMuestra(e.$5.first, e.$8);
    await BaseDatos.i.guardarPrenda(Prenda(
      nombre: e.$1,
      categoriaId: cat(e.$2),
      publico: e.$3,
      precio: e.$4,
      notas: e.$7,
      foto: foto,
      variantes: [
        for (final t in e.$6)
          for (final c in e.$5)
            Variante(
              color: c,
              talla: t,
              cantidad: azar(5),
              precio: t == 'XXL' ? e.$4 + 20 : null,
            ),
      ],
    ));
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// Dibuja una "foto" de muestra: fondo del color de la prenda + ícono.
Future<String> _fotoMuestra(String color, IconData icono) async {
  const lado = 800.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final base = paletaColores[color] ?? Colors.grey;
  final r = const Offset(0, 0) & const Size(lado, lado);
  c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, Colors.white, .35)!,
            Color.lerp(base, Colors.black, .35)!,
          ],
        ).createShader(r));
  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icono.codePoint),
      style: TextStyle(
        fontFamily: icono.fontFamily,
        package: icono.fontPackage,
        fontSize: 460,
        color: Colors.white.withValues(alpha: .88),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, Offset((lado - tp.width) / 2, (lado - tp.height) / 2));
  final img = await rec.endRecording().toImage(lado.toInt(), lado.toInt());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  final nombre = 'demo_${DateTime.now().microsecondsSinceEpoch}.png';
  await File(p.join(BaseDatos.i.carpetaFotos.path, nombre))
      .writeAsBytes(bytes!.buffer.asUint8List());
  return nombre;
}
