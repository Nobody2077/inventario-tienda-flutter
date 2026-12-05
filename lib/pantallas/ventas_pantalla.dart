// Dashboard de ventas: total del período, prendas vendidas, barras por día,
// lo más vendido y la lista de ventas con opción de deshacer.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../catalogo.dart';
import '../db.dart';
import '../estilo/vidrio.dart';
import '../sonido.dart';

enum Periodo { hoy, semana, mes }

extension on Periodo {
  String get texto => switch (this) {
        Periodo.hoy => 'Hoy',
        Periodo.semana => '7 días',
        Periodo.mes => '30 días',
      };
  int get dias => switch (this) {
        Periodo.hoy => 1,
        Periodo.semana => 7,
        Periodo.mes => 30,
      };
}

/// Medianoche de hace (dias - 1) días: "Hoy" empieza a las 00:00 de hoy.
DateTime inicioPeriodo(Periodo per, [DateTime? ahora]) {
  final a = ahora ?? DateTime.now();
  return DateTime(a.year, a.month, a.day - (per.dias - 1));
}

class VentasPantalla extends StatefulWidget {
  const VentasPantalla({super.key});

  @override
  State<VentasPantalla> createState() => _VentasPantallaState();
}

class _VentasPantallaState extends State<VentasPantalla> {
  Periodo _per = Periodo.hoy;
  List<Venta>? _ventas;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final v = await BaseDatos.i.ventas(desde: inicioPeriodo(_per));
    if (mounted) setState(() => _ventas = v);
  }

  Future<void> _anular(Venta v) async {
    final si = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Deshacer esta venta?'),
        content: Text('${v.nombre} · ${v.color} · talla ${v.talla} · '
            '${formatoPrecio(v.precio)}\n\nLa prenda vuelve al stock.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('No')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Deshacer')),
        ],
      ),
    );
    if (si != true) return;
    await BaseDatos.i.anularVenta(v);
    Sonido.tocar(Son.borrar);
    await _cargar();
    if (mounted) aviso(context, 'Venta deshecha. La prenda volvió al stock.');
  }

  @override
  Widget build(BuildContext context) {
    final ventas = _ventas;
    return Scaffold(
      body: FondoVidrio(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(children: [
                BotonVidrio(
                  desenfoque: true,
                  radio: 22,
                  etiqueta: 'Volver',
                  padding: const EdgeInsets.all(14),
                  alTocar: () => Navigator.pop(context),
                  child: const Icon(PhosphorIconsBold.arrowLeft, size: 26),
                ),
                const SizedBox(width: 14),
                const Text('Ventas',
                    style:
                        TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const Spacer(),
                for (final p in Periodo.values) ...[
                  const SizedBox(width: 8),
                  ChipVidrio(
                    texto: p.texto,
                    elegido: p == _per,
                    alTocar: () {
                      setState(() => _per = p);
                      _cargar();
                    },
                  ),
                ],
              ]),
            ),
            Expanded(
              child: ventas == null
                  ? const Center(child: CircularProgressIndicator())
                  : _contenido(ventas),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _contenido(List<Venta> ventas) {
    final r = resumirVentas(ventas);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      children: [
        Row(children: [
          Expanded(
              child: _Cifra('Total ${_per.texto.toLowerCase()}',
                  formatoPrecio(r.total), Tono.precio)),
          const SizedBox(width: 12),
          Expanded(
              child: _Cifra('Prendas vendidas', '${r.cantidad}', Tono.acento)),
          const SizedBox(width: 12),
          Expanded(
              child: _Cifra(
                  'Promedio por prenda',
                  r.cantidad == 0
                      ? '—'
                      : formatoPrecio(r.total / r.cantidad),
                  Tono.texto)),
        ]),
        if (ventas.isEmpty) ...[
          const SizedBox(height: 60),
          const Icon(PhosphorIconsRegular.receipt,
              size: 72, color: Tono.textoTenue),
          const SizedBox(height: 12),
          const Text('Todavía no hay ventas en este período.\n'
              'En la ficha de una prenda toca − para registrar una venta.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Tono.textoSuave)),
        ] else ...[
          if (_per != Periodo.hoy) ...[
            const TituloSeccion('Por día'),
            _Barras(r.porDia, inicioPeriodo(_per), _per.dias),
          ],
          const TituloSeccion('Lo más vendido'),
          Vidrio(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              for (final e in r.masVendidas)
                ListTile(
                  title: Text(e.key, style: const TextStyle(fontSize: 18)),
                  trailing: Text('${e.value} u.',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
          const TituloSeccion('Detalle'),
          Vidrio(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              for (final v in ventas)
                ListTile(
                  leading: Text(_hora(v.fecha),
                      style: const TextStyle(
                          fontSize: 16, color: Tono.textoSuave)),
                  title: Text(v.nombre, style: const TextStyle(fontSize: 18)),
                  subtitle: Text('${v.color} · talla ${v.talla}'
                      '${_per == Periodo.hoy ? '' : ' · ${_fecha(v.fecha)}'}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(formatoPrecio(v.precio),
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Tono.precio)),
                    IconButton(
                      tooltip: 'Deshacer venta',
                      iconSize: 26,
                      onPressed: () => _anular(v),
                      icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise),
                    ),
                  ]),
                ),
            ]),
          ),
        ],
      ],
    );
  }

  static String _dos(int n) => n.toString().padLeft(2, '0');
  static String _hora(DateTime d) => '${_dos(d.hour)}:${_dos(d.minute)}';
  static String _fecha(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}';
}

class _Cifra extends StatelessWidget {
  final String titulo, valor;
  final Color color;
  const _Cifra(this.titulo, this.valor, this.color);

  @override
  Widget build(BuildContext context) => Vidrio(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo,
              style: const TextStyle(fontSize: 16, color: Tono.textoSuave)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(valor,
                style: TextStyle(
                    fontSize: 38, fontWeight: FontWeight.w900, color: color)),
          ),
        ]),
      );
}

/// Barras simples, una por día del período (sin librerías de gráficos).
class _Barras extends StatelessWidget {
  final Map<DateTime, double> porDia;
  final DateTime desde;
  final int dias;
  const _Barras(this.porDia, this.desde, this.dias);

  @override
  Widget build(BuildContext context) {
    final lista = [
      for (var k = 0; k < dias; k++)
        DateTime(desde.year, desde.month, desde.day + k)
    ];
    final max = porDia.values.fold<double>(0, (a, b) => b > a ? b : a);
    return Vidrio(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: SizedBox(
        height: 180,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final d in lista)
            Expanded(
              child: Semantics(
                label: '${d.day}/${d.month}: '
                    '${formatoPrecio(porDia[d] ?? 0)}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: FractionallySizedBox(
                            heightFactor:
                                max == 0 ? 0 : (porDia[d] ?? 0) / max,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Tono.acento.withValues(alpha: .8),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(dias <= 7 || d.day % 5 == 0 ? '${d.day}' : '',
                            style: const TextStyle(
                                fontSize: 13, color: Tono.textoSuave)),
                      ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
