// Ficha de una prenda: foto grande, precio enorme y cuadrícula de stock
// (tallas en filas, colores en columnas) con botones − y +.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../catalogo.dart';
import '../db.dart';
import '../estilo/vidrio.dart';
import '../sonido.dart';
import 'editar.dart';
import 'inicio.dart' show rutaSuave;

class Ficha extends StatefulWidget {
  final Prenda prenda;
  final List<Categoria> cats;
  const Ficha({super.key, required this.prenda, required this.cats});

  @override
  State<Ficha> createState() => _FichaState();
}

class _FichaState extends State<Ficha> {
  late Prenda p = widget.prenda;

  Categoria? get _cat {
    for (final c in widget.cats) {
      if (c.id == p.categoriaId) return c;
    }
    return null;
  }

  Future<void> _recargar() async {
    final todas = await BaseDatos.i.prendas(widget.cats);
    final nueva = todas.where((x) => x.id == p.id).firstOrNull;
    if (!mounted) return;
    if (nueva == null) {
      Navigator.pop(context);
    } else {
      setState(() => p = nueva);
    }
  }

  Future<void> _cambiar(Variante v, int delta) async {
    if (delta < 0) return _vender(v);
    Sonido.tocar(Son.sumar);
    setState(() => v.cantidad += delta);
    await BaseDatos.i.cambiarCantidad(v.id!, v.cantidad);
  }

  bool _vendiendo = false; // bloquea el doble toque mientras se guarda

  /// "−" = vender: pregunta el precio cobrado (ya viene escrito; se cambia
  /// solo si hubo rebaja) y registra la venta con persistencia.
  Future<void> _vender(Variante v) async {
    if (_vendiendo || v.cantidad <= 0) return;
    final base = v.precio ?? p.precio;
    final c = TextEditingController(
        text: base == base.roundToDouble()
            ? base.toInt().toString()
            : base.toString());
    final precio = await showDialog<double>(
      context: context,
      builder: (ctx) {
        void ok() {
          final n = double.tryParse(c.text.replaceAll(',', '.'));
          if (n != null && n > 0) Navigator.pop(ctx, n);
        }

        return AlertDialog(
          title: Text('Vender ${p.nombre}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${v.color} · talla ${v.talla}',
                style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            TextField(
              controller: c,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(
                  labelText: 'Precio cobrado', prefixText: 'Bs '),
              onSubmitted: (_) => ok(),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            FilledButton(onPressed: ok, child: const Text('Vender')),
          ],
        );
      },
    );
    liberarAlCerrar(c);
    if (precio == null || !mounted) return;

    setState(() => _vendiendo = true);
    // El código se crea UNA vez por venta confirmada.
    final codigo = nuevoCodigoVenta(v.id!);
    final ok = await BaseDatos.i.registrarVenta(
        codigo: codigo, prenda: p, variante: v, precio: precio);
    if (!mounted) return;
    setState(() => _vendiendo = false);
    if (ok) {
      Sonido.tocar(Son.vender);
      aviso(context,
          'Vendida: ${p.nombre} · ${v.color} · talla ${v.talla} · '
          '${formatoPrecio(precio)}. Quedan ${v.cantidad - 1}.');
    }
    await _recargar(); // muestra el stock real de la base
  }

  Future<void> _escribirCantidad(Variante v) async {
    final c = TextEditingController(text: '${v.cantidad}');
    final r = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${v.color} · talla ${v.talla}'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 28),
          decoration: const InputDecoration(labelText: 'Cantidad en stock'),
          onSubmitted: (t) => Navigator.pop(ctx, int.tryParse(t)),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)),
              child: const Text('Guardar')),
        ],
      ),
    );
    liberarAlCerrar(c);
    if (r != null && r >= 0) {
      setState(() => v.cantidad = r);
      await BaseDatos.i.cambiarCantidad(v.id!, r);
    }
  }

  Future<void> _editar({bool plantilla = false}) async {
    final ok = await Navigator.of(context).push<bool>(rutaSuave(
        Editar(cats: widget.cats, base: p, comoPlantilla: plantilla)));
    if (ok != true || !mounted) return;
    if (plantilla) {
      Navigator.pop(context); // vuelve al inicio, donde aparece la nueva
    } else {
      _recargar();
    }
  }

  Future<void> _borrar() async {
    final seguro = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Borrar "${p.nombre}"?'),
        content: const Text('Se borra la prenda, su foto y todo su stock.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Tono.peligro),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Borrar')),
        ],
      ),
    );
    if (seguro == true) {
      Sonido.tocar(Son.borrar);
      await BaseDatos.i.borrarPrenda(p);
      if (mounted) Navigator.pop(context);
    }
  }

  void _verFoto() {
    final f = BaseDatos.i.archivoFoto(p.foto);
    if (f == null || !f.existsSync()) return;
    Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black87,
      pageBuilder: (ctx, _, _) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Center(
          child: Hero(
            tag: 'foto-${p.id}',
            child: InteractiveViewer(maxScale: 5, child: Image.file(f)),
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoVidrio(
        child: SafeArea(
          child: Column(
            children: [
              _barra(),
              Expanded(
                child: LayoutBuilder(builder: (ctx, cons) {
                  final ancho = cons.maxWidth > 900;
                  if (ancho) {
                    // Tablet en horizontal: foto a la izquierda, datos a la derecha.
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: cons.maxWidth * .40,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
                            child: _foto(),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(8, 4, 16, 32),
                            child: _datos(),
                          ),
                        ),
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(children: [
                      SizedBox(height: cons.maxHeight * .45, child: _foto()),
                      const SizedBox(height: 16),
                      _datos(),
                    ]),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barra() {
    Widget boton(IconData ic, String txt, VoidCallback f, {Color? color}) =>
        Padding(
          padding: const EdgeInsets.only(left: 10),
          child: BotonVidrio(
            desenfoque: true,
            radio: 22,
            etiqueta: txt,
            alTocar: f,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(ic, size: 24, color: color),
              const SizedBox(width: 8),
              Text(txt,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: color)),
            ]),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          BotonVidrio(
            desenfoque: true,
            radio: 22,
            etiqueta: 'Volver',
            alTocar: () => Navigator.pop(context),
            padding: const EdgeInsets.all(14),
            child: const Icon(PhosphorIconsBold.arrowLeft, size: 26),
          ),
          const Spacer(),
          Flexible(
            flex: 8,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(children: [
                boton(PhosphorIconsRegular.copy, 'Usar como plantilla',
                    () => _editar(plantilla: true)),
                boton(PhosphorIconsRegular.pencilSimple, 'Editar', _editar),
                boton(PhosphorIconsRegular.trash, 'Borrar', _borrar,
                    color: Tono.peligro),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _foto() {
    final f = BaseDatos.i.archivoFoto(p.foto);
    final hay = f != null && f.existsSync();
    return Semantics(
      button: hay,
      label: hay ? 'Foto de ${p.nombre}. Toca para verla en grande' : 'Sin foto',
      child: GestureDetector(
      onTap: hay ? _verFoto : null,
      child: Vidrio(
        radio: 28,
        padding: const EdgeInsets.all(6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Hero(
            tag: 'foto-${p.id}',
            child: hay
                ? Image.file(f,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    cacheWidth: 1200)
                : Container(
                    color: Colors.white.withValues(alpha: .04),
                    alignment: Alignment.center,
                    child: IconoCategoria(_cat?.icono ?? 'otro',
                        tamano: 120, color: Tono.textoTenue),
                  ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _datos() {
    final tallas = p.tallas..sort(compararTallas);
    final colores = p.colores;
    final min = p.precioMin ?? p.precio, max = p.precioMax ?? p.precio;

    Variante? buscar(String c, String t) {
      for (final v in p.variantes) {
        if (v.color == c && v.talla == t) return v;
      }
      return null;
    }

    double? precioTalla(String t) {
      for (final v in p.variantes) {
        if (v.talla == t && v.precio != null) return v.precio;
      }
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.nombre,
            style: const TextStyle(
                fontSize: 32, fontWeight: FontWeight.w800, height: 1.1)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (_cat != null)
            _etiqueta(IconoCategoria(_cat!.icono, tamano: 20), _cat!.nombre),
          for (final pub in p.publico)
            _etiqueta(const Icon(PhosphorIconsRegular.user, size: 18), pub),
        ]),
        const SizedBox(height: 16),
        Vidrio(
          radio: 26,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    min == max
                        ? formatoPrecio(min)
                        : '${formatoPrecio(min)} – ${max.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 60,
                        fontWeight: FontWeight.w900,
                        color: Tono.precio,
                        height: 1),
                  ),
                ),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${p.stockTotal}',
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: p.stockTotal == 0 ? Tono.peligro : Colors.white)),
                const Text('en stock',
                    style: TextStyle(color: Tono.textoTenue, fontSize: 15)),
              ]),
            ],
          ),
        ),
        if (p.notas.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Vidrio(
            radio: 20,
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(PhosphorIconsRegular.notePencil,
                  color: Tono.acento, size: 24),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(p.notas,
                      style: const TextStyle(fontSize: 18, height: 1.4))),
            ]),
          ),
        ],
        const TituloSeccion('Stock por talla y color'),
        if (p.variantes.isEmpty)
          const Text('Sin tallas ni colores registrados.',
              style: TextStyle(color: Tono.textoTenue, fontSize: 16))
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(children: [
                  const SizedBox(),
                  for (final c in colores)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                      child: Column(children: [
                        PuntoColor(c, tamano: 30),
                        const SizedBox(height: 4),
                        Text(c,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                ]),
                for (final t in tallas)
                  TableRow(children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t,
                              style: const TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.w800)),
                          if (precioTalla(t) != null)
                            Text(formatoPrecio(precioTalla(t)!),
                                style: const TextStyle(
                                    color: Tono.precio,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    for (final c in colores)
                      Padding(
                        padding: const EdgeInsets.all(5),
                        child: buscar(c, t) == null
                            ? const Center(
                                child: Text('—',
                                    style: TextStyle(color: Tono.textoTenue)))
                            : _celda(buscar(c, t)!),
                      ),
                  ]),
              ],
            ),
          ),
        const SizedBox(height: 8),
        const Text('Toca el número para escribir la cantidad. "−" cuando vendes.',
            style: TextStyle(color: Tono.textoTenue, fontSize: 14)),
      ],
    );
  }

  Widget _etiqueta(Widget ic, String txt) => Vidrio(
        radio: 18,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ic,
          const SizedBox(width: 6),
          Text(txt, style: const TextStyle(fontSize: 16)),
        ]),
      );

  Widget _celda(Variante v) {
    final cero = v.cantidad == 0;
    return Vidrio(
      radio: 18,
      padding: const EdgeInsets.all(4),
      tinte: cero ? const Color(0x55FF6B81) : null,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _mini(PhosphorIconsBold.minus, 'Restar uno a ${v.color} ${v.talla}',
            cero ? null : () => _cambiar(v, -1)),
        Semantics(
          label: '${v.color} talla ${v.talla}: ${v.cantidad}',
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _escribirCantidad(v),
            child: SizedBox(
              width: 52,
              height: 48,
              child: Center(
                child: Text('${v.cantidad}',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: cero ? Colors.white : Colors.white)),
              ),
            ),
          ),
        ),
        _mini(PhosphorIconsBold.plus, 'Sumar uno a ${v.color} ${v.talla}',
            () => _cambiar(v, 1)),
      ]),
    );
  }

  Widget _mini(IconData ic, String etiqueta, VoidCallback? f) => IconButton(
        tooltip: etiqueta,
        onPressed: f,
        iconSize: 22,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(ic),
      );
}
