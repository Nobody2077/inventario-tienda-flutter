// Sistema visual "Liquid Glass" (vidrio líquido, inspirado en iOS).
//
// Idea clave: el vidrio solo se ve bonito si DETRÁS hay algo con color.
// Por eso el fondo tiene manchas de luz de colores, y encima van paneles
// translúcidos con:
//   1. desenfoque del fondo (BackdropFilter)  -> solo en pocas piezas,
//      porque es caro para la GPU;
//   2. degradado blanco translúcido           -> el "cuerpo" del vidrio;
//   3. borde fino con brillo arriba           -> el reflejo del canto.
//
// Las tarjetas de prendas (pueden ser cientos) usan vidrio SIN desenfoque:
// se ve casi igual sobre fondo oscuro y la lista sigue fluida.

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../sonido.dart';

class Tono {
  static const fondoA = Color(0xFF070A18);
  static const fondoB = Color(0xFF141034);
  static const acento = Color(0xFF7DF9D9); // menta
  static const acentoOscuro = Color(0xFF0B2B26);
  static const precio = Color(0xFFFFD66B); // amarillo cálido, buen contraste
  static const peligro = Color(0xFFFF6B81);
  static const texto = Colors.white;
  static const textoSuave = Color(0xCCFFFFFF); // 80 %
  static const textoTenue = Color(0x99FFFFFF); // 60 %
}

ThemeData temaVidrio() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Tono.acento,
      brightness: Brightness.dark,
      primary: Tono.acento,
      onPrimary: Tono.acentoOscuro,
      surface: const Color(0xFF181A2E),
    ),
    scaffoldBackgroundColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Tono.texto,
      displayColor: Tono.texto,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: .07),
      labelStyle: const TextStyle(color: Tono.textoSuave),
      hintStyle: const TextStyle(color: Tono.textoTenue),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: .18)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: .18)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Tono.acento, width: 1.6),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xF0181A2E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: Colors.white.withValues(alpha: .18)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xF0252840),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

/// Fondo oscuro con manchas de luz. Se pinta una sola vez
/// (RepaintBoundary) y no se vuelve a dibujar al hacer scroll.
class FondoVidrio extends StatelessWidget {
  final Widget child;
  const FondoVidrio({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: CustomPaint(painter: _PintorFondo())),
        child,
      ],
    );
  }
}

class _PintorFondo extends CustomPainter {
  const _PintorFondo();

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Tono.fondoA, Tono.fondoB],
          ).createShader(r));

    void mancha(double fx, double fy, double radio, Color c) {
      final centro = Offset(s.width * fx, s.height * fy);
      final rad = s.shortestSide * radio;
      canvas.drawCircle(
          centro,
          rad,
          Paint()
            ..shader = RadialGradient(colors: [c, c.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: centro, radius: rad)));
    }

    mancha(0.10, 0.05, 0.75, const Color(0x66D6337A)); // magenta
    mancha(0.95, 0.30, 0.70, const Color(0x5520C9A6)); // turquesa
    mancha(0.30, 0.95, 0.80, const Color(0x553D5AFE)); // azul
    mancha(0.85, 0.95, 0.50, const Color(0x40FFB547)); // ámbar
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Panel de vidrio.
class Vidrio extends StatelessWidget {
  final Widget child;
  final double radio;
  final EdgeInsetsGeometry? padding;
  final bool desenfoque;
  final Color? tinte;
  final double opacidad; // intensidad del cuerpo blanco

  const Vidrio({
    super.key,
    required this.child,
    this.radio = 24,
    this.padding,
    this.desenfoque = false,
    this.tinte,
    this.opacidad = 1,
  });

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radio);
    final t = tinte;
    Widget caja = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: t == null
              ? [
                  Colors.white.withValues(alpha: .15 * opacidad),
                  Colors.white.withValues(alpha: .05 * opacidad),
                ]
              : [t.withValues(alpha: .92), t.withValues(alpha: .72)],
        ),
        border: Border.all(
            color: Colors.white.withValues(alpha: t == null ? .22 : .55),
            width: 1),
      ),
      // Reflejo: una franja de luz suave en la parte de arriba.
      foregroundDecoration: BoxDecoration(
        borderRadius: br,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .35],
          colors: [
            Colors.white.withValues(alpha: .10),
            Colors.white.withValues(alpha: 0),
          ],
        ),
      ),
      child: child,
    );
    if (!desenfoque) return caja;
    return ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: caja,
      ),
    );
  }
}

/// Botón de vidrio: se "hunde" un poco al presionarlo (como en iOS).
/// Tamaño mínimo 56 px para que sea fácil de tocar (accesibilidad).
class BotonVidrio extends StatefulWidget {
  final Widget child;
  final VoidCallback? alTocar;
  final VoidCallback? alMantener;
  final double radio;
  final EdgeInsetsGeometry padding;
  final bool desenfoque;
  final Color? tinte;
  final String? etiqueta; // lo que lee TalkBack
  final double minimo;
  final Son? sonido; // null = sin sonido (la acción pone el suyo)

  const BotonVidrio({
    super.key,
    required this.child,
    this.alTocar,
    this.alMantener,
    this.radio = 20,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.desenfoque = false,
    this.tinte,
    this.etiqueta,
    this.minimo = 56,
    this.sonido = Son.toque,
  });

  @override
  State<BotonVidrio> createState() => _BotonVidrioState();
}

class _BotonVidrioState extends State<BotonVidrio> {
  bool _abajo = false;

  @override
  Widget build(BuildContext context) {
    final activo = widget.alTocar != null || widget.alMantener != null;
    return Semantics(
      button: true,
      label: widget.etiqueta,
      enabled: activo,
      child: GestureDetector(
        onTapDown: activo ? (_) => setState(() => _abajo = true) : null,
        onTapUp: activo ? (_) => setState(() => _abajo = false) : null,
        onTapCancel: () => setState(() => _abajo = false),
        onTap: widget.alTocar == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                if (widget.sonido != null) Sonido.tocar(widget.sonido!);
                widget.alTocar!();
              },
        onLongPress: widget.alMantener == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                setState(() => _abajo = false);
                widget.alMantener!();
              },
        child: AnimatedScale(
          scale: _abajo ? .95 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: activo ? 1 : .45,
            duration: const Duration(milliseconds: 150),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: widget.minimo, minWidth: widget.minimo),
              child: Vidrio(
                radio: widget.radio,
                padding: widget.padding,
                desenfoque: widget.desenfoque,
                tinte: widget.tinte,
                opacidad: _abajo ? 1.8 : 1,
                child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip seleccionable: cuando está elegido se llena de color menta.
class ChipVidrio extends StatelessWidget {
  final String texto;
  final bool elegido;
  final VoidCallback? alTocar;
  final VoidCallback? alMantener;
  final Widget? inicio;
  final double alto;

  const ChipVidrio({
    super.key,
    required this.texto,
    required this.elegido,
    this.alTocar,
    this.alMantener,
    this.inicio,
    this.alto = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: elegido,
      child: BotonVidrio(
        alTocar: alTocar,
        alMantener: alMantener,
        radio: alto / 2,
        minimo: alto,
        tinte: elegido ? Tono.acento : null,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        etiqueta: texto,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (inicio != null) ...[inicio!, const SizedBox(width: 8)],
            Text(
              texto,
              style: TextStyle(
                fontSize: 16,
                fontWeight: elegido ? FontWeight.w700 : FontWeight.w500,
                color: elegido ? Tono.acentoOscuro : Tono.texto,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Título de sección.
class TituloSeccion extends StatelessWidget {
  final String texto;
  final Widget? accion;
  const TituloSeccion(this.texto, {super.key, this.accion});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(texto,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .2)),
          ),
          ?accion,
        ],
      ),
    );
  }
}

/// Muestra un aviso abajo.
void aviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}

/// Libera el controlador de texto de un diálogo cuando ya terminó su
/// animación de salida. Si se libera apenas se cierra, el diálogo que se va
/// desvaneciendo todavía lo usa y Flutter falla ('_dependents.isEmpty').
void liberarAlCerrar(ChangeNotifier c) =>
    Future<void>.delayed(const Duration(milliseconds: 600), c.dispose);
