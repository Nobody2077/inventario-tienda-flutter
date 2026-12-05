// Registrar o editar una prenda. También sirve para "usar como plantilla":
// copia categoría, público, precio, colores y tallas de otra prenda para
// registrar una parecida en segundos.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as pth;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../catalogo.dart';
import '../db.dart';
import '../estilo/vidrio.dart';
import '../sonido.dart';

class Editar extends StatefulWidget {
  final List<Categoria> cats;
  final Prenda? base;
  final bool comoPlantilla;
  final int? categoriaInicial;
  const Editar({
    super.key,
    required this.cats,
    this.base,
    this.comoPlantilla = false,
    this.categoriaInicial,
  });

  @override
  State<Editar> createState() => _EditarState();
}

class _EditarState extends State<Editar> {
  // Recordados durante la sesión: la siguiente prenda nueva arranca con la
  // misma categoría y público que la anterior (registras más rápido).
  static int? _ultimaCategoria;
  static List<String> _ultimoPublico = [];

  final _nombre = TextEditingController();
  final _precio = TextEditingController();
  final _notas = TextEditingController();
  final _picker = ImagePicker();

  String? _fotoGuardada; // archivo que ya estaba en la base
  File? _fotoNueva; // elegida ahora (cámara o galería)
  int? _categoria;
  List<String> _publico = [];
  final List<String> _colores = [];
  final List<String> _tallas = [];
  final Map<String, int> _cant = {}; // 'color|talla' -> cantidad
  final Map<String, double> _precioTalla = {}; // talla -> precio especial
  String _grupo = 'Letras';
  bool _guardando = false;

  bool get _editando => widget.base != null && !widget.comoPlantilla;

  @override
  void initState() {
    super.initState();
    final b = widget.base;
    if (b != null) {
      _nombre.text = widget.comoPlantilla ? '' : b.nombre;
      _precio.text = b.precio == 0 ? '' : _num(b.precio);
      _notas.text = widget.comoPlantilla ? '' : b.notas;
      _fotoGuardada = widget.comoPlantilla ? null : b.foto;
      _categoria = b.categoriaId;
      _publico = [...b.publico];
      _colores.addAll(b.colores);
      _tallas.addAll(b.tallas..sort(compararTallas));
      for (final v in b.variantes) {
        _cant['${v.color}|${v.talla}'] = widget.comoPlantilla ? 0 : v.cantidad;
        if (v.precio != null) _precioTalla[v.talla] = v.precio!;
      }
    } else {
      _categoria = widget.categoriaInicial ?? _ultimaCategoria;
      _publico = [..._ultimoPublico];
    }
    _grupo = _tallas.isEmpty
        ? grupoSugerido(_publico)
        : gruposTallas.entries
                .where((e) => e.value.contains(_tallas.first))
                .map((e) => e.key)
                .firstOrNull ??
            grupoSugerido(_publico);
  }

  @override
  void dispose() {
    _nombre.dispose();
    _precio.dispose();
    _notas.dispose();
    super.dispose();
  }

  String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  // ---------------- Foto ----------------

  Future<void> _elegirFoto(ImageSource origen) async {
    try {
      final x = await _picker.pickImage(
        source: origen,
        maxWidth: 1400, // suficiente para verla nítida, sin llenar la memoria
        imageQuality: 82,
      );
      if (x != null) setState(() => _fotoNueva = File(x.path));
    } on PlatformException catch (e) {
      if (!mounted) return;
      if (e.code == 'camera_access_denied') {
        aviso(context,
            'Sin permiso de cámara. Actívalo en Ajustes > Apps > Inventario Tienda > Permisos, o usa Galería.');
      } else {
        aviso(context, 'No se pudo abrir: ${e.message ?? e.code}');
      }
    } catch (e) {
      if (mounted) aviso(context, 'No se pudo abrir: $e');
    }
  }

  // ---------------- Guardar ----------------

  Future<void> _guardar() async {
    if (_guardando) return;
    final precio =
        double.tryParse(_precio.text.replaceAll(',', '.').trim()) ?? 0;
    var nombre = _nombre.text.trim();
    if (nombre.isEmpty) {
      // Si no escribes nombre, se arma uno: "Falda · Rojo".
      final cat = widget.cats.where((c) => c.id == _categoria).firstOrNull;
      nombre = [
        if (cat != null) cat.nombre,
        if (_colores.isNotEmpty) _colores.first,
      ].join(' · ');
    }
    if (nombre.isEmpty) {
      aviso(context, 'Escribe un nombre o elige una categoría');
      return;
    }
    if (precio <= 0) {
      aviso(context, 'Falta el precio');
      return;
    }
    setState(() => _guardando = true);

    // Si no eligió colores o tallas, se guarda una sola combinación.
    final colores = _colores.isEmpty ? ['Sin color'] : _colores;
    final tallas = _tallas.isEmpty ? ['Única'] : _tallas;

    String? foto = _fotoGuardada;
    if (_fotoNueva != null) {
      final nombreArchivo = 'p_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _fotoNueva!
          .copy(pth.join(BaseDatos.i.carpetaFotos.path, nombreArchivo));
      // Al reemplazar la foto se borra la vieja para no llenar la tablet.
      final vieja = BaseDatos.i.archivoFoto(_fotoGuardada);
      if (vieja != null && vieja.existsSync()) vieja.deleteSync();
      foto = nombreArchivo;
    }

    final pr = Prenda(
      id: _editando ? widget.base!.id : null,
      nombre: nombre,
      categoriaId: _categoria,
      publico: _publico,
      precio: precio,
      foto: foto,
      notas: _notas.text.trim(),
      variantes: [
        for (final t in tallas)
          for (final c in colores)
            Variante(
              color: c,
              talla: t,
              cantidad: _cant['$c|$t'] ?? 0,
              precio: _precioTalla[t],
            ),
      ],
    );
    await BaseDatos.i.guardarPrenda(pr);
    Sonido.tocar(Son.guardar);
    _ultimaCategoria = _categoria;
    _ultimoPublico = [..._publico];
    if (mounted) Navigator.pop(context, true);
  }

  // ---------------- Pantalla ----------------

  @override
  Widget build(BuildContext context) {
    final titulo = _editando
        ? 'Editar prenda'
        : widget.comoPlantilla
            ? 'Nueva desde plantilla'
            : 'Nueva prenda';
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
                  etiqueta: 'Cancelar',
                  padding: const EdgeInsets.all(14),
                  alTocar: () => Navigator.pop(context, false),
                  child: const Icon(PhosphorIconsBold.x, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(titulo,
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800)),
                ),
                BotonVidrio(
                  desenfoque: true,
                  tinte: Tono.acento,
                  radio: 22,
                  etiqueta: 'Guardar prenda',
                  sonido: null, // suena "guardar" al terminar, no un clic
                  alTocar: _guardando ? null : _guardar,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    _guardando
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Tono.acentoOscuro))
                        : const Icon(PhosphorIconsBold.check,
                            color: Tono.acentoOscuro, size: 24),
                    const SizedBox(width: 8),
                    const Text('Guardar',
                        style: TextStyle(
                            color: Tono.acentoOscuro,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (ctx, cons) {
                final ancho = cons.maxWidth > 900;
                final izquierda = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _seccionFoto(ancho ? 360 : 280),
                    const SizedBox(height: 16),
                    _campos(),
                  ],
                );
                final derecha = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _seccionCategoria(),
                    _seccionPublico(),
                    _seccionColores(),
                    _seccionTallas(),
                    _seccionCantidades(),
                    const SizedBox(height: 40),
                  ],
                );
                if (ancho) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: cons.maxWidth * .36,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 8, 40),
                          child: izquierda,
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
                          child: derecha,
                        ),
                      ),
                    ],
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [izquierda, derecha],
                  ),
                );
              }),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _seccionFoto(double alto) {
    final guardada = BaseDatos.i.archivoFoto(_fotoGuardada);
    Widget? imagen;
    if (_fotoNueva != null) {
      imagen = Image.file(_fotoNueva!, fit: BoxFit.cover, cacheWidth: 900);
    } else if (guardada != null && guardada.existsSync()) {
      imagen = Image.file(guardada, fit: BoxFit.cover, cacheWidth: 900);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: alto,
        child: Vidrio(
          radio: 28,
          padding: const EdgeInsets.all(6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: imagen ??
                const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(PhosphorIconsThin.camera,
                        size: 80, color: Tono.textoTenue),
                    SizedBox(height: 8),
                    Text('Sin foto',
                        style: TextStyle(color: Tono.textoTenue, fontSize: 17)),
                  ]),
                ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: BotonVidrio(
            etiqueta: 'Tomar foto con la cámara',
            alTocar: () => _elegirFoto(ImageSource.camera),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(PhosphorIconsRegular.camera, size: 26),
              SizedBox(width: 10),
              Text('Cámara', style: TextStyle(fontSize: 17)),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: BotonVidrio(
            etiqueta: 'Elegir foto de la galería',
            alTocar: () => _elegirFoto(ImageSource.gallery),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(PhosphorIconsRegular.images, size: 26),
              SizedBox(width: 10),
              Text('Galería', style: TextStyle(fontSize: 17)),
            ]),
          ),
        ),
      ]),
    ]);
  }

  Widget _campos() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _nombre,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 20),
        decoration: const InputDecoration(
          labelText: 'Nombre (opcional)',
          hintText: 'Ej.: Falda plisada larga',
          prefixIcon: Icon(PhosphorIconsRegular.tag),
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _precio,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        style: const TextStyle(
            fontSize: 30, fontWeight: FontWeight.w800, color: Tono.precio),
        decoration: const InputDecoration(
          labelText: 'Precio',
          prefixText: 'Bs  ',
          prefixStyle: TextStyle(fontSize: 22, color: Tono.precio),
        ),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: _notas,
        maxLines: 3,
        minLines: 2,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 18),
        decoration: const InputDecoration(
          labelText: 'Notas (opcional)',
          hintText: 'Precio mínimo, tela, llega más el lunes…',
          alignLabelWithHint: true,
        ),
      ),
    ]);
  }

  Widget _seccionCategoria() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TituloSeccion('Categoría'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in widget.cats)
          SizedBox(
            width: 128,
            height: 104,
            child: BotonVidrio(
              radio: 22,
              tinte: _categoria == c.id ? Tono.acento : null,
              etiqueta: c.nombre,
              padding: const EdgeInsets.all(8),
              alTocar: () => setState(() => _categoria = c.id),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconoCategoria(c.icono,
                    tamano: 32,
                    color: _categoria == c.id
                        ? Tono.acentoOscuro
                        : Colors.white),
                const SizedBox(height: 6),
                Text(c.nombre,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _categoria == c.id
                            ? Tono.acentoOscuro
                            : Colors.white)),
              ]),
            ),
          ),
      ]),
    ]);
  }

  Widget _seccionPublico() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TituloSeccion('Para quién (puedes elegir varios)'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final pub in publicos)
          ChipVidrio(
            texto: pub,
            elegido: _publico.contains(pub),
            alTocar: () => setState(() {
              _publico.contains(pub) ? _publico.remove(pub) : _publico.add(pub);
              if (_tallas.isEmpty) _grupo = grupoSugerido(_publico);
            }),
          ),
      ]),
    ]);
  }

  Widget _seccionColores() {
    final extra = _colores.where((c) => !paletaColores.containsKey(c));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TituloSeccion('Colores que hay'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in [...paletaColores.keys, ...extra])
          ChipVidrio(
            texto: c,
            elegido: _colores.contains(c),
            inicio: PuntoColor(c, tamano: 22),
            alTocar: () => setState(
                () => _colores.contains(c) ? _colores.remove(c) : _colores.add(c)),
          ),
        ChipVidrio(
          texto: 'Otro color',
          elegido: false,
          inicio: const Icon(PhosphorIconsRegular.plus, size: 20),
          alTocar: () async {
            final t = await _pedirTexto('Otro color', 'Ej.: Vino, Floreado');
            if (t != null && !_colores.contains(t)) {
              setState(() => _colores.add(t));
            }
          },
        ),
      ]),
    ]);
  }

  Widget _seccionTallas() {
    final delGrupo = gruposTallas[_grupo]!;
    final otras = _tallas.where((t) => !delGrupo.contains(t));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloSeccion('Tallas',
          accion: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              for (final g in gruposTallas.keys)
                ButtonSegment(value: g, label: Text(g)),
            ],
            selected: {_grupo},
            onSelectionChanged: (s) => setState(() => _grupo = s.first),
          )),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final t in [...delGrupo, ...otras])
          ChipVidrio(
            texto: t,
            elegido: _tallas.contains(t),
            alTocar: () => setState(() {
              _tallas.contains(t) ? _tallas.remove(t) : _tallas.add(t);
              _tallas.sort(compararTallas);
            }),
          ),
        ChipVidrio(
          texto: 'Otra talla',
          elegido: false,
          inicio: const Icon(PhosphorIconsRegular.plus, size: 20),
          alTocar: () async {
            final t = await _pedirTexto('Otra talla', 'Ej.: 18, 3XL, 6-12 meses');
            if (t != null && !_tallas.contains(t)) {
              setState(() {
                _tallas.add(t);
                _tallas.sort(compararTallas);
              });
            }
          },
        ),
      ]),
    ]);
  }

  Widget _seccionCantidades() {
    final colores = _colores.isEmpty ? ['Sin color'] : _colores;
    final tallas = _tallas.isEmpty ? ['Única'] : _tallas;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TituloSeccion('Cantidad en stock'),
      const Text(
          'Toca + / − o el número para escribirlo. Toca la talla para ponerle un precio distinto.',
          style: TextStyle(color: Tono.textoTenue, fontSize: 15)),
      const SizedBox(height: 10),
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
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                  child: Column(children: [
                    PuntoColor(c, tamano: 26),
                    const SizedBox(height: 4),
                    Text(c, style: const TextStyle(fontSize: 14)),
                  ]),
                ),
            ]),
            for (final t in tallas)
              TableRow(children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _pedirPrecioTalla(t),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t,
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w800)),
                        Text(
                          _precioTalla[t] != null
                              ? formatoPrecio(_precioTalla[t]!)
                              : 'precio base',
                          style: TextStyle(
                              fontSize: 13,
                              color: _precioTalla[t] != null
                                  ? Tono.precio
                                  : Tono.textoTenue),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final c in colores)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: _celda(c, t),
                  ),
              ]),
          ],
        ),
      ),
    ]);
  }

  Widget _celda(String c, String t) {
    final k = '$c|$t';
    final n = _cant[k] ?? 0;
    return Vidrio(
      radio: 16,
      padding: const EdgeInsets.all(2),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'Restar',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
          onPressed: n == 0
              ? null
              : () {
                  Sonido.tocar(Son.toque);
                  setState(() => _cant[k] = n - 1);
                },
          icon: const Icon(PhosphorIconsBold.minus, size: 18),
        ),
        InkWell(
          onTap: () async {
            final r = await _pedirTexto('$c · talla $t', 'Cantidad',
                inicial: '$n', numero: true);
            final v = int.tryParse(r ?? '');
            if (v != null && v >= 0) setState(() => _cant[k] = v);
          },
          child: SizedBox(
            width: 44,
            height: 48,
            child: Center(
              child: Text('$n',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: n == 0 ? Tono.textoTenue : Colors.white)),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Sumar',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
          onPressed: () {
            Sonido.tocar(Son.sumar);
            setState(() => _cant[k] = n + 1);
          },
          icon: const Icon(PhosphorIconsBold.plus, size: 18),
        ),
      ]),
    );
  }

  Future<void> _pedirPrecioTalla(String t) async {
    final r = await _pedirTexto(
      'Precio de la talla $t',
      'Vacío = usa el precio base',
      inicial: _precioTalla[t] == null ? '' : _num(_precioTalla[t]!),
      numero: true,
      vacioPermitido: true,
    );
    if (r == null) return;
    setState(() {
      final v = double.tryParse(r.replaceAll(',', '.'));
      if (v == null || v <= 0) {
        _precioTalla.remove(t);
      } else {
        _precioTalla[t] = v;
      }
    });
  }

  Future<String?> _pedirTexto(String titulo, String pista,
      {String inicial = '',
      bool numero = false,
      bool vacioPermitido = false}) async {
    final c = TextEditingController(text: inicial);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: numero
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(fontSize: 24),
          decoration: InputDecoration(hintText: pista),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Aceptar')),
        ],
      ),
    );
    liberarAlCerrar(c);
    if (r == null) return null;
    if (r.isEmpty && !vacioPermitido) return null;
    return r;
  }
}
