// Pantalla principal: buscador + público + botones de categoría (estilo
// kiosco) + resultados.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../catalogo.dart';
import '../db.dart';
import '../estilo/vidrio.dart';
import 'ajustes_pantalla.dart';
import 'editar.dart';
import 'ficha.dart';
import 'intro.dart' show Aparecer;
import 'ventas_pantalla.dart';

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  final _buscador = TextEditingController();
  final _foco = FocusNode();
  List<Categoria> _cats = [];
  List<Prenda> _prendas = [];
  String? _publico; // null = todos
  int? _categoria; // null = ninguna elegida
  bool _verTodo = false;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _buscador.addListener(() => setState(() {}));
    _cargar();
  }

  @override
  void dispose() {
    _buscador.dispose();
    _foco.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    final cats = await BaseDatos.i.categorias();
    final prs = await BaseDatos.i.prendas(cats);
    if (!mounted) return;
    setState(() {
      _cats = cats;
      _prendas = prs;
      _cargando = false;
    });
  }

  bool _pasaPublico(Prenda p) =>
      _publico == null ||
      p.publico.isEmpty ||
      p.publico.contains(_publico) ||
      p.publico.contains('Unisex');

  /// El buscador: cada palabra que escribes debe aparecer en algún lado de
  /// la prenda (nombre, categoría, color, talla, notas). "falda roja 6"
  /// encuentra la falda que tiene color rojo y talla 6.
  List<Prenda> get _filtradas => filtrarPrendas(_prendas,
      texto: _buscador.text, categoria: _categoria, publico: _publico);

  bool get _mostrandoResultados =>
      _buscador.text.trim().isNotEmpty || _categoria != null || _verTodo;

  void _limpiar() {
    _buscador.clear();
    _foco.unfocus();
    setState(() {
      _categoria = null;
      _verTodo = false;
    });
  }

  Future<void> _abrirFicha(Prenda p) async {
    _foco.unfocus();
    await Navigator.of(context).push(_ruta(Ficha(prenda: p, cats: _cats)));
    _cargar();
  }

  Future<void> _nueva() async {
    _foco.unfocus();
    final ok = await Navigator.of(context).push<bool>(
        _ruta(Editar(cats: _cats, categoriaInicial: _categoria)));
    if (ok == true) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // El botón "atrás" primero limpia la búsqueda antes de salir.
      canPop: !_mostrandoResultados,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho) _limpiar();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: FondoVidrio(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _barraSuperior(),
                _filaPublico(),
                Expanded(
                  child: _cargando
                      ? const Center(child: CircularProgressIndicator())
                      : AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _mostrandoResultados
                              ? _resultados()
                              : _categorias(),
                        ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: BotonVidrio(
          alTocar: _nueva,
          desenfoque: true,
          tinte: Tono.acento,
          radio: 28,
          minimo: 64,
          etiqueta: 'Registrar nueva prenda',
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(PhosphorIconsBold.plus, color: Tono.acentoOscuro, size: 24),
            SizedBox(width: 10),
            Text('Nueva prenda',
                style: TextStyle(
                    color: Tono.acentoOscuro,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
    );
  }

  // ---------------- Barra superior con buscador ----------------

  Widget _barraSuperior() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Vidrio(
              desenfoque: true,
              radio: 28,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  const Icon(PhosphorIconsRegular.magnifyingGlass,
                      size: 28, color: Tono.textoSuave),
                  Expanded(
                    child: TextField(
                      controller: _buscador,
                      focusNode: _foco,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 22),
                      decoration: const InputDecoration(
                        hintText: 'Buscar: falda roja, chompa niña, talla M…',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 20),
                      ),
                    ),
                  ),
                  if (_mostrandoResultados)
                    IconButton(
                      tooltip: 'Limpiar búsqueda',
                      iconSize: 28,
                      onPressed: _limpiar,
                      icon: const Icon(PhosphorIconsRegular.xCircle),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          BotonVidrio(
            desenfoque: true,
            radio: 28,
            minimo: 64,
            etiqueta: 'Ventas',
            padding: const EdgeInsets.all(16),
            alTocar: () async {
              _foco.unfocus();
              await Navigator.of(context)
                  .push(_ruta(const VentasPantalla()));
              _cargar(); // deshacer una venta devuelve stock
            },
            child: const Icon(PhosphorIconsRegular.chartBar, size: 30),
          ),
          const SizedBox(width: 12),
          BotonVidrio(
            desenfoque: true,
            radio: 28,
            minimo: 64,
            etiqueta: 'Ajustes',
            padding: const EdgeInsets.all(16),
            alTocar: () async {
              _foco.unfocus();
              await Navigator.of(context)
                  .push(_ruta(const AjustesPantalla()));
              _cargar(); // por si restauraron o cambió algo
            },
            child: const Icon(PhosphorIconsRegular.gearSix, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _filaPublico() {
    final opciones = <String?>[null, ...publicos];
    return SizedBox(
      height: 64,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: opciones.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final o = opciones[i];
          return ChipVidrio(
            texto: o ?? 'Todos',
            elegido: _publico == o,
            alTocar: () => setState(() => _publico = o),
          );
        },
      ),
    );
  }

  // ---------------- Categorías (botones grandes) ----------------

  Widget _categorias() {
    final cuenta = <int?, int>{};
    for (final p in _prendas.where(_pasaPublico)) {
      cuenta[p.categoriaId] = (cuenta[p.categoriaId] ?? 0) + 1;
    }
    final recientes = _prendas.where(_pasaPublico).take(12).toList();

    return CustomScrollView(
      key: const ValueKey('cats'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: TituloSeccion('Categorías',
                accion: Text('${_prendas.length} prendas',
                    style: const TextStyle(
                        color: Tono.textoTenue, fontSize: 16))),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.05,
            ),
            delegate: SliverChildListDelegate(_enCascada([
              _botonCategoria(
                icono: const Icon(PhosphorIconsRegular.squaresFour,
                    size: 40, color: Tono.acento),
                nombre: 'Todas',
                cantidad: _prendas.where(_pasaPublico).length,
                alTocar: () => setState(() => _verTodo = true),
              ),
              for (final c in _cats)
                _botonCategoria(
                  icono: IconoCategoria(c.icono, tamano: 40),
                  nombre: c.nombre,
                  cantidad: cuenta[c.id] ?? 0,
                  alTocar: () => setState(() => _categoria = c.id),
                  alMantener: () => _editarCategoria(c),
                ),
              _botonCategoria(
                icono: const Icon(PhosphorIconsRegular.plusCircle,
                    size: 40, color: Tono.textoTenue),
                nombre: 'Nueva categoría',
                alTocar: () => _editarCategoria(null),
              ),
            ])),
          ),
        ),
        if (recientes.isNotEmpty) ...[
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
                child: TituloSeccion('Registradas hace poco')),
          ),
          _rejillaPrendas(recientes),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _botonCategoria({
    required Widget icono,
    required String nombre,
    int? cantidad,
    required VoidCallback alTocar,
    VoidCallback? alMantener,
  }) {
    return BotonVidrio(
      alTocar: alTocar,
      alMantener: alMantener,
      radio: 26,
      etiqueta: cantidad == null ? nombre : '$nombre, $cantidad prendas',
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icono,
          const SizedBox(height: 10),
          Text(nombre,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          if (cantidad != null)
            Text('$cantidad',
                style: const TextStyle(fontSize: 14, color: Tono.textoTenue)),
        ],
      ),
    );
  }

  // ---------------- Resultados ----------------

  Widget _resultados() {
    final lista = _filtradas;
    Categoria? cat;
    for (final c in _cats) {
      if (c.id == _categoria) cat = c;
    }
    return CustomScrollView(
      key: const ValueKey('res'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: Row(
                children: [
                  if (cat != null)
                    ChipVidrio(
                      texto: cat.nombre,
                      elegido: true,
                      inicio: const Icon(PhosphorIconsBold.x,
                          size: 18, color: Tono.acentoOscuro),
                      alTocar: () => setState(() => _categoria = null),
                    ),
                  if (cat != null) const SizedBox(width: 12),
                  Text(
                    lista.length == 1
                        ? '1 prenda'
                        : '${lista.length} prendas',
                    style: const TextStyle(
                        fontSize: 17, color: Tono.textoSuave),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (lista.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(PhosphorIconsRegular.magnifyingGlass,
                    size: 64, color: Tono.textoTenue),
                const SizedBox(height: 12),
                const Text('No encontré nada',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                const Text('Prueba con otra palabra o cambia el público',
                    style: TextStyle(fontSize: 16, color: Tono.textoTenue)),
                const SizedBox(height: 120),
              ]),
            ),
          )
        else
          _rejillaPrendas(lista),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  Widget _rejillaPrendas(List<Prenda> lista) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 270,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: .70,
        ),
        delegate: SliverChildBuilderDelegate(
          (_, i) => TarjetaPrenda(
            prenda: lista[i],
            cats: _cats,
            alTocar: () => _abrirFicha(lista[i]),
          ),
          childCount: lista.length,
        ),
      ),
    );
  }

  // ---------------- Categorías ----------------

  /// Envuelve cada botón para que aparezcan uno tras otro.
  List<Widget> _enCascada(List<Widget> hijos) => [
        for (var k = 0; k < hijos.length; k++)
          Aparecer(indice: k, child: hijos[k]),
      ];

  Future<void> _editarCategoria(Categoria? c) async {
    final nombre = TextEditingController(text: c?.nombre ?? '');
    var icono = c?.icono ?? 'etiqueta';
    final enUso =
        c == null ? 0 : _prendas.where((p) => p.categoriaId == c.id).length;

    final accion = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(c == null ? 'Nueva categoría' : 'Editar categoría'),
          content: SizedBox(
            width: 520,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nombre,
                autofocus: c == null,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 20),
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              const SizedBox(height: 16),
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Ícono', style: TextStyle(fontSize: 16))),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in clavesIconos)
                        BotonVidrio(
                          radio: 16,
                          padding: const EdgeInsets.all(8),
                          tinte: k == icono ? Tono.acento : null,
                          etiqueta: k,
                          alTocar: () => setD(() => icono = k),
                          child: IconoCategoria(k,
                              tamano: 30,
                              color: k == icono
                                  ? Tono.acentoOscuro
                                  : Colors.white),
                        ),
                    ],
                  ),
                ),
              ),
            ]),
          ),
          actions: [
            if (c != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'borrar'),
                child: const Text('Borrar',
                    style: TextStyle(color: Tono.peligro)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, 'guardar'),
                child: const Text('Guardar')),
          ],
        ),
      ),
    );
    final texto = nombre.text.trim();
    liberarAlCerrar(nombre);

    if (accion == 'guardar' && texto.isNotEmpty) {
      if (c == null) {
        await BaseDatos.i.crearCategoria(texto, icono);
      } else {
        await BaseDatos.i.editarCategoria(c.id, texto, icono);
      }
      _cargar();
    } else if (accion == 'borrar' && c != null) {
      if (!mounted) return;
      final seguro = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('¿Borrar "${c.nombre}"?'),
          content: Text(enUso == 0
              ? 'No tiene prendas.'
              : 'Sus $enUso prendas NO se borran: quedan sin categoría y '
                  'las encuentras con el buscador o en "Todas".'),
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
        await BaseDatos.i.borrarCategoria(c.id);
        if (_categoria == c.id) _categoria = null;
        _cargar();
      }
    }
  }
}

/// Transición suave entre pantallas (aparece con fundido y leve zoom).
Route<T> _ruta<T>(Widget pantalla) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => pantalla,
      transitionsBuilder: (_, a, _, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(
              scale: Tween(begin: .97, end: 1.0).animate(c), child: child),
        );
      },
    );

Route<T> rutaSuave<T>(Widget pantalla) => _ruta<T>(pantalla);

/// Tarjeta de una prenda en la rejilla.
class TarjetaPrenda extends StatelessWidget {
  final Prenda prenda;
  final List<Categoria> cats;
  final VoidCallback alTocar;
  const TarjetaPrenda(
      {super.key,
      required this.prenda,
      required this.cats,
      required this.alTocar});

  @override
  Widget build(BuildContext context) {
    final p = prenda;
    final foto = BaseDatos.i.archivoFoto(p.foto);
    final stock = p.stockTotal;
    final min = p.precioMin ?? p.precio, max = p.precioMax ?? p.precio;
    final precio = min == max
        ? formatoPrecio(min)
        : '${formatoPrecio(min)} – ${max.toStringAsFixed(0)}';
    final colores = p.colores;
    final conStock = p.coloresConStock;
    String icono = 'otro';
    for (final c in cats) {
      if (c.id == p.categoriaId) icono = c.icono;
    }

    return BotonVidrio(
      alTocar: alTocar,
      radio: 24,
      padding: EdgeInsets.zero,
      etiqueta: '${p.nombre}, $precio, $stock en stock',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(23)),
              child: Hero(
                tag: 'foto-${p.id}',
                child: foto != null && foto.existsSync()
                    ? Image.file(foto,
                        fit: BoxFit.cover,
                        cacheWidth: 420, // decodifica pequeña: scroll fluido
                        gaplessPlayback: true)
                    : Container(
                        color: Colors.white.withValues(alpha: .04),
                        alignment: Alignment.center,
                        child: IconoCategoria(icono,
                            tamano: 64, color: Tono.textoTenue),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(precio,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Tono.precio)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final c in colores.take(6))
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: PuntoColor(c,
                            tamano: 18, apagado: !conStock.contains(c)),
                      ),
                    if (colores.length > 6)
                      Text('+${colores.length - 6}',
                          style: const TextStyle(color: Tono.textoTenue)),
                    const Spacer(),
                    Text(
                      stock == 0 ? 'Agotado' : '$stock u.',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: stock == 0 ? Tono.peligro : Tono.textoSuave,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
