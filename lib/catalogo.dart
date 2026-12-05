// Catálogo fijo de la app: íconos de categoría, paleta de colores de ropa,
// tallas sugeridas y tipos de público.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

// ------------------------------------------------------------------
// Íconos de categoría
// ------------------------------------------------------------------
// La mayoría vienen de Phosphor Icons (licencia MIT). Falda, corbata y
// chompa no existen en ningún paquete, así que se dibujan a mano con un
// CustomPainter imitando el trazo de Phosphor.

const Map<String, IconData> _iconosPhosphor = {
  'flor': PhosphorIconsRegular.flowerLotus,
  'vestido': PhosphorIconsRegular.dress,
  'blusa': PhosphorIconsRegular.coatHanger,
  'camisa': PhosphorIconsRegular.shirtFolded,
  'chamarra': PhosphorIconsRegular.hoodie,
  'polera': PhosphorIconsRegular.tShirt,
  'pantalon': PhosphorIconsRegular.pants,
  'conjunto': PhosphorIconsRegular.stack,
  'pijama': PhosphorIconsRegular.moonStars,
  'accesorio': PhosphorIconsRegular.handbag,
  'bebe': PhosphorIconsRegular.baby,
  'zapatilla': PhosphorIconsRegular.sneaker,
  'taco': PhosphorIconsRegular.highHeel,
  'media': PhosphorIconsRegular.sock,
  'cinturon': PhosphorIconsRegular.belt,
  'gorra': PhosphorIconsRegular.baseballCap,
  'lentes': PhosphorIconsRegular.eyeglasses,
  'regalo': PhosphorIconsRegular.gift,
  'corona': PhosphorIconsRegular.crown,
  'invierno': PhosphorIconsRegular.snowflake,
  'etiqueta': PhosphorIconsRegular.tag,
  'reloj': PhosphorIconsRegular.watch,
  'bolsa': PhosphorIconsRegular.shoppingBag,
  'corazon': PhosphorIconsRegular.heart,
  'brillo': PhosphorIconsRegular.sparkle,
  'otro': PhosphorIconsRegular.package,
};

const _iconosDibujados = ['falda', 'corbata', 'chompa'];

/// Todas las claves que se pueden elegir al crear una categoría.
final List<String> clavesIconos = [
  'falda', 'corbata', 'chompa', ..._iconosPhosphor.keys,
];

class IconoCategoria extends StatelessWidget {
  final String clave;
  final double tamano;
  final Color color;
  const IconoCategoria(this.clave,
      {super.key, this.tamano = 32, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    if (_iconosDibujados.contains(clave)) {
      return SizedBox.square(
        dimension: tamano,
        child: CustomPaint(painter: _PintorIcono(clave, color)),
      );
    }
    return Icon(_iconosPhosphor[clave] ?? PhosphorIconsRegular.package,
        size: tamano, color: color);
  }
}

class _PintorIcono extends CustomPainter {
  final String clave;
  final Color color;
  _PintorIcono(this.clave, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Se dibuja en una cuadrícula de 24x24, como los íconos de Phosphor.
    canvas.scale(size.width / 24, size.height / 24);
    final lapiz = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    switch (clave) {
      case 'falda':
        // Pretina + falda acampanada con pliegues.
        canvas.drawRRect(
            RRect.fromLTRBR(7, 3.5, 17, 6.5, const Radius.circular(1)), lapiz);
        final cuerpo = Path()
          ..moveTo(7, 6.5)
          ..lineTo(3.5, 19)
          ..quadraticBezierTo(12, 21.5, 20.5, 19)
          ..lineTo(17, 6.5);
        canvas.drawPath(cuerpo, lapiz);
        canvas.drawLine(const Offset(10, 6.5), const Offset(8.5, 19.8), lapiz);
        canvas.drawLine(const Offset(14, 6.5), const Offset(15.5, 19.8), lapiz);
      case 'corbata':
        // Cuello + nudo + hoja de la corbata.
        canvas.drawPath(
            Path()
              ..moveTo(10, 3)
              ..lineTo(14, 3)
              ..lineTo(13.2, 6.5)
              ..lineTo(10.8, 6.5)
              ..close(),
            lapiz);
        canvas.drawPath(
            Path()
              ..moveTo(10.8, 6.5)
              ..lineTo(8.8, 17)
              ..lineTo(12, 21)
              ..lineTo(15.2, 17)
              ..lineTo(13.2, 6.5),
            lapiz);
        canvas.drawLine(
            const Offset(9.6, 12.8), const Offset(14.4, 10.2), lapiz);
      case 'chompa':
        // Chompa de manga larga con cuello redondo y puños.
        final c = Path()
          ..moveTo(9, 4)
          ..quadraticBezierTo(12, 6.5, 15, 4)
          ..lineTo(19, 6)
          ..lineTo(21, 18)
          ..lineTo(18.5, 18.5)
          ..lineTo(17, 11)
          ..lineTo(17, 20)
          ..lineTo(7, 20)
          ..lineTo(7, 11)
          ..lineTo(5.5, 18.5)
          ..lineTo(3, 18)
          ..lineTo(5, 6)
          ..close();
        canvas.drawPath(c, lapiz);
        canvas.drawLine(const Offset(7, 18), const Offset(17, 18), lapiz);
    }
  }

  @override
  bool shouldRepaint(_PintorIcono old) =>
      old.clave != clave || old.color != color;
}

// ------------------------------------------------------------------
// Colores de ropa
// ------------------------------------------------------------------
// Se guarda el NOMBRE del color en la base (texto), no el código; así el
// buscador encuentra "azul marino" escribiendo "marino".

const Map<String, Color> paletaColores = {
  'Negro': Color(0xFF1B1B1F),
  'Blanco': Color(0xFFF7F7F2),
  'Crema': Color(0xFFF1E6CC),
  'Beige': Color(0xFFD8C3A0),
  'Gris': Color(0xFF8E9096),
  'Café': Color(0xFF6F4A32),
  'Rojo': Color(0xFFD7263D),
  'Guindo': Color(0xFF7B1E3A),
  'Rosado': Color(0xFFF4A6C1),
  'Fucsia': Color(0xFFE0218A),
  'Naranja': Color(0xFFF28C28),
  'Amarillo': Color(0xFFF6D33C),
  'Verde': Color(0xFF2E9E5B),
  'Verde oliva': Color(0xFF6B7A3A),
  'Turquesa': Color(0xFF1FB5B0),
  'Celeste': Color(0xFF8CCBF0),
  'Azul': Color(0xFF2F6FDE),
  'Azul marino': Color(0xFF1C2D5A),
  'Morado': Color(0xFF6E3FB6),
  'Lila': Color(0xFFC3A6E6),
  'Dorado': Color(0xFFD4AF37),
  'Plateado': Color(0xFFC0C4CC),
  'Estampado': Color(0x00000000), // se pinta como arcoíris
};

class PuntoColor extends StatelessWidget {
  final String nombre;
  final double tamano;
  final bool apagado; // sin stock
  const PuntoColor(this.nombre,
      {super.key, this.tamano = 22, this.apagado = false});

  @override
  Widget build(BuildContext context) {
    final c = paletaColores[nombre];
    final esEstampado = nombre == 'Estampado';
    return Opacity(
      opacity: apagado ? 0.30 : 1,
      child: Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: esEstampado ? null : (c ?? Colors.grey.shade600),
          gradient: esEstampado
              ? const SweepGradient(colors: [
                  Color(0xFFD7263D),
                  Color(0xFFF6D33C),
                  Color(0xFF2E9E5B),
                  Color(0xFF2F6FDE),
                  Color(0xFF6E3FB6),
                  Color(0xFFD7263D),
                ], transform: GradientRotation(math.pi / 4))
              : null,
          border: Border.all(color: Colors.white.withValues(alpha: .55), width: 1.4),
        ),
        // Color escrito a mano (no está en la paleta): se muestra su inicial.
        child: c == null && !esEstampado
            ? Center(
                child: Text(nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
                    style: TextStyle(
                        fontSize: tamano * .5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)))
            : null,
      ),
    );
  }
}

// ------------------------------------------------------------------
// Tallas y público
// ------------------------------------------------------------------

const Map<String, List<String>> gruposTallas = {
  'Niños': ['2', '4', '6', '8', '10', '12', '14', '16'],
  'Letras': ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL'],
  'Números': ['28', '30', '32', '34', '36', '38', '40', '42'],
  'Única': ['Única'],
};

const List<String> publicos = ['Niña', 'Niño', 'Señora', 'Señor', 'Unisex'];

/// Grupo de tallas que se sugiere según el público elegido.
String grupoSugerido(List<String> publico) {
  if (publico.any((p) => p == 'Niña' || p == 'Niño')) return 'Niños';
  return 'Letras';
}

/// Orden natural de tallas: 2 < 4 < 10, XS < S < M < L < XL.
int compararTallas(String a, String b) {
  const letras = ['XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL'];
  final ia = letras.indexOf(a.toUpperCase());
  final ib = letras.indexOf(b.toUpperCase());
  if (ia >= 0 && ib >= 0) return ia.compareTo(ib);
  final na = int.tryParse(a), nb = int.tryParse(b);
  if (na != null && nb != null) return na.compareTo(nb);
  if (na != null) return -1;
  if (nb != null) return 1;
  return a.compareTo(b);
}

String formatoPrecio(double v) {
  final s = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  return 'Bs $s';
}
