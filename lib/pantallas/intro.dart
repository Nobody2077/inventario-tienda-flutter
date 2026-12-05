// Animación de entrada (~1,3 s): un círculo de vidrio con el gancho de ropa
// aparece con un pequeño rebote, luego el nombre sube con fundido y la app
// pasa al inicio. Si las animaciones están apagadas en Ajustes, se salta.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../ajustes.dart';
import '../estilo/vidrio.dart';
import 'inicio.dart';

class Intro extends StatefulWidget {
  const Intro({super.key});
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300));

  // Una sola animación de 0 a 1 dividida en tramos (Interval): así se
  // coordina todo sin varios controladores.
  late final _escala = CurvedAnimation(
      parent: _c, curve: const Interval(0, .55, curve: Curves.easeOutBack));
  late final _brillo =
      CurvedAnimation(parent: _c, curve: const Interval(.15, .7));
  late final _titulo = CurvedAnimation(
      parent: _c, curve: const Interval(.4, .9, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    if (!Ajustes.i.animaciones) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _irAlInicio());
      return;
    }
    _c.forward().whenComplete(_irAlInicio);
  }

  void _irAlInicio() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, _, _) => const Inicio(),
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoVidrio(
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: _escala.value,
                  child: Container(
                    width: 168,
                    height: 168,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Tono.acento
                              .withValues(alpha: .35 * _brillo.value),
                          blurRadius: 60,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Vidrio(
                      radio: 84,
                      desenfoque: true,
                      child: Center(
                        child: Icon(PhosphorIconsRegular.coatHanger,
                            size: 88, color: Tono.acento),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Opacity(
                  opacity: _titulo.value,
                  child: Transform.translate(
                    offset: Offset(0, 24 * (1 - _titulo.value)),
                    child: const Column(children: [
                      Text('Inventario Tienda',
                          style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .4)),
                      SizedBox(height: 6),
                      Text('Precios, colores y stock a la mano',
                          style:
                              TextStyle(fontSize: 18, color: Tono.textoSuave)),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hace aparecer un hijo con fundido + leve subida, con retraso según su
/// posición en la lista (efecto "cascada").
class Aparecer extends StatelessWidget {
  final int indice;
  final Widget child;
  const Aparecer({super.key, required this.indice, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!Ajustes.i.animaciones) return child;
    final retraso = (indice * 40).clamp(0, 600);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + retraso),
      curve: Interval(retraso / (320 + retraso), 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: c),
      ),
    );
  }
}
