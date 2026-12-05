// Base de datos local (SQLite) de la tienda.
//
// Tres tablas:
//   categorias  -> los botones grandes del inicio (Faldas, Camisas...)
//   prendas     -> una fila por prenda: foto, nombre, precio base...
//   variantes   -> una fila por combinación color + talla, con su stock
//
// Separar prendas y variantes se llama "normalizar": la foto y el nombre
// no se repiten por cada talla y color.

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class Categoria {
  final int id;
  final String nombre;
  final String icono; // clave del ícono (ver catalogo.dart)
  final int orden;
  Categoria(this.id, this.nombre, this.icono, this.orden);

  factory Categoria.desdeFila(Map<String, Object?> f) => Categoria(
        f['id'] as int,
        f['nombre'] as String,
        (f['icono'] as String?) ?? 'otro',
        (f['orden'] as int?) ?? 0,
      );
}

class Variante {
  int? id;
  String color;
  String talla;
  int cantidad;
  double? precio; // null = usa el precio base de la prenda
  Variante({
    this.id,
    required this.color,
    required this.talla,
    this.cantidad = 0,
    this.precio,
  });

  factory Variante.desdeFila(Map<String, Object?> f) => Variante(
        id: f['id'] as int,
        color: f['color'] as String,
        talla: f['talla'] as String,
        cantidad: (f['cantidad'] as int?) ?? 0,
        precio: (f['precio'] as num?)?.toDouble(),
      );
}

class Prenda {
  int? id;
  String nombre;
  int? categoriaId;
  List<String> publico; // Niña, Niño, Señora, Señor, Unisex
  double precio;
  String? foto; // nombre de archivo dentro de la carpeta fotos/
  String notas;
  int actualizado;
  List<Variante> variantes;

  // Calculado al cargar, para que el buscador sea instantáneo.
  String textoBusqueda = '';
  String categoriaNombre = '';

  Prenda({
    this.id,
    required this.nombre,
    this.categoriaId,
    List<String>? publico,
    this.precio = 0,
    this.foto,
    this.notas = '',
    int? actualizado,
    List<Variante>? variantes,
  })  : publico = publico ?? [],
        actualizado = actualizado ?? DateTime.now().millisecondsSinceEpoch,
        variantes = variantes ?? [];

  int get stockTotal => variantes.fold(0, (s, v) => s + v.cantidad);

  List<String> get colores {
    final vistos = <String>[];
    for (final v in variantes) {
      if (!vistos.contains(v.color)) vistos.add(v.color);
    }
    return vistos;
  }

  List<String> get tallas {
    final vistas = <String>[];
    for (final v in variantes) {
      if (!vistas.contains(v.talla)) vistas.add(v.talla);
    }
    return vistas;
  }

  /// Colores que todavía tienen al menos una unidad.
  List<String> get coloresConStock {
    final r = <String>[];
    for (final v in variantes) {
      if (v.cantidad > 0 && !r.contains(v.color)) r.add(v.color);
    }
    return r;
  }

  double? get precioMin {
    final ps = [precio, ...variantes.map((v) => v.precio).whereType<double>()];
    return ps.isEmpty ? null : ps.reduce((a, b) => a < b ? a : b);
  }

  double? get precioMax {
    final ps = [precio, ...variantes.map((v) => v.precio).whereType<double>()];
    return ps.isEmpty ? null : ps.reduce((a, b) => a > b ? a : b);
  }
}

/// Quita tildes y pasa a minúsculas: "Señora Chompa" -> "senora chompa".
/// Así el buscador encuentra aunque escribas sin tildes.
String normalizar(String s) {
  const con = 'áéíóúüñàèìòùâêîôû';
  const sin = 'aeiouunaeiouaeiou';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    final i = con.indexOf(c);
    b.write(i >= 0 ? sin[i] : c);
  }
  return b.toString();
}

/// Raíz de una palabra para buscar sin importar género ni plural:
/// "roja" -> "roj" (encuentra "Rojo"), "faldas" -> "fald", "blancas" -> "blanc".
/// Las palabras cortas (tallas como "m", "xl", "10") quedan igual.
String raiz(String w) {
  if (w.length <= 3) return w;
  var r = w;
  if (r.endsWith('es') && r.length > 4) {
    r = r.substring(0, r.length - 2);
  } else if (r.endsWith('s')) {
    r = r.substring(0, r.length - 1);
  }
  if (r.length > 3 && (r.endsWith('a') || r.endsWith('o') || r.endsWith('e'))) {
    r = r.substring(0, r.length - 1);
  }
  return r;
}

/// Todo lo buscable de una prenda en un solo texto normalizado.
String textoBusqueda(Prenda pr) => normalizar([
      pr.nombre,
      pr.categoriaNombre,
      pr.publico.join(' '),
      pr.notas,
      pr.colores.join(' '),
      pr.tallas.map((t) => 'talla$t $t').join(' '),
    ].join(' '));

/// Convierte lo que escribe el usuario en raíces: "Falda ROJA" -> [fald, roj].
List<String> palabrasBusqueda(String texto) => normalizar(texto)
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map(raiz)
    .toList();

/// Filtro del inicio: categoría, público y palabras (todas deben aparecer).
/// Una prenda sin público, o Unisex, aparece en cualquier filtro de público.
List<Prenda> filtrarPrendas(List<Prenda> prendas,
    {String texto = '', int? categoria, String? publico}) {
  final palabras = palabrasBusqueda(texto);
  return prendas.where((p) {
    if (categoria != null && p.categoriaId != categoria) return false;
    if (publico != null &&
        p.publico.isNotEmpty &&
        !p.publico.contains(publico) &&
        !p.publico.contains('Unisex')) {
      return false;
    }
    return palabras.every((w) => p.textoBusqueda.contains(w));
  }).toList();
}

// ---------- Ventas ----------

/// Una venta es HISTORIA: guarda una copia del nombre, color, talla y del
/// precio cobrado, para que no cambie si luego se edita o borra la prenda.
class Venta {
  final int? id;
  final String codigo; // único: evita registrar dos veces la misma venta
  final int? prendaId;
  final String nombre, color, talla;
  final double precio;
  final DateTime fecha;
  const Venta({
    this.id,
    required this.codigo,
    this.prendaId,
    required this.nombre,
    required this.color,
    required this.talla,
    required this.precio,
    required this.fecha,
  });

  factory Venta.desdeFila(Map<String, Object?> f) => Venta(
        id: f['id'] as int,
        codigo: f['codigo'] as String,
        prendaId: f['prenda_id'] as int?,
        nombre: f['nombre'] as String,
        color: f['color'] as String,
        talla: f['talla'] as String,
        precio: (f['precio'] as num).toDouble(),
        fecha: DateTime.fromMillisecondsSinceEpoch(f['fecha'] as int),
      );
}

/// Código de una venta: se crea UNA vez cuando se confirma la venta. Si el
/// mismo intento llega dos veces (doble toque, reintento tras un cuelgue),
/// trae el mismo código y la base lo rechaza.
String nuevoCodigoVenta(int varianteId) =>
    'v${DateTime.now().microsecondsSinceEpoch}-$varianteId';

class ResumenVentas {
  final double total;
  final int cantidad;
  final List<MapEntry<String, int>> masVendidas; // nombre -> unidades
  final Map<DateTime, double> porDia; // día (00:00) -> Bs
  const ResumenVentas(this.total, this.cantidad, this.masVendidas, this.porDia);
}

/// Función pura (sin base de datos) para poder probarla directamente.
ResumenVentas resumirVentas(List<Venta> ventas, {int top = 5}) {
  var total = 0.0;
  final unidades = <String, int>{};
  final porDia = <DateTime, double>{};
  for (final v in ventas) {
    total += v.precio;
    unidades[v.nombre] = (unidades[v.nombre] ?? 0) + 1;
    final dia = DateTime(v.fecha.year, v.fecha.month, v.fecha.day);
    porDia[dia] = (porDia[dia] ?? 0) + v.precio;
  }
  final orden = unidades.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return ResumenVentas(
      total, ventas.length, orden.take(top).toList(), porDia);
}

class BaseDatos {
  BaseDatos._();
  static final BaseDatos i = BaseDatos._();

  late Database _db;
  late Directory carpetaFotos;
  late String rutaDb;

  static const categoriasIniciales = [
    ['Faldas', 'falda'],
    ['Faldas cristianas', 'flor'],
    ['Vestidos', 'vestido'],
    ['Blusas', 'blusa'],
    ['Camisas', 'camisa'],
    ['Corbatas', 'corbata'],
    ['Chompas', 'chompa'],
    ['Chamarras', 'chamarra'],
    ['Poleras', 'polera'],
    ['Pantalones', 'pantalon'],
    ['Conjuntos', 'conjunto'],
    ['Pijamas', 'pijama'],
    ['Accesorios', 'accesorio'],
    ['Otros', 'otro'],
  ];

  // Para las pruebas: permiten abrir la base en una carpeta temporal de la PC
  // (con sqflite_common_ffi) en vez de en el teléfono.
  String? _carpetaBase;
  DatabaseFactory? _fabrica;

  Future<void> abrir({String? carpetaBase, DatabaseFactory? fabrica}) async {
    _carpetaBase = carpetaBase ?? _carpetaBase;
    _fabrica = fabrica ?? _fabrica;
    final base =
        _carpetaBase ?? (await getApplicationDocumentsDirectory()).path;
    carpetaFotos = Directory(p.join(base, 'fotos'));
    if (!carpetaFotos.existsSync()) carpetaFotos.createSync(recursive: true);
    rutaDb = _carpetaBase != null
        ? p.join(_carpetaBase!, 'tienda.db')
        : p.join(await getDatabasesPath(), 'tienda.db');

    _db = await (_fabrica ?? databaseFactory).openDatabase(
      rutaDb,
      options: OpenDatabaseOptions(
      version: 3,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      // v2: tabla de ajustes. v3: tabla de ventas. onUpgrade las crea en las
      // tablets que ya tenían una versión anterior, SIN tocar las prendas.
      onUpgrade: (db, antes, ahora) async {
        if (antes < 2) await _crearAjustes(db);
        if (antes < 3) await _crearVentas(db);
      },
      onCreate: (db, v) async {
        await _crearAjustes(db);
        await db.execute('''
          CREATE TABLE categorias(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL,
            icono TEXT,
            orden INTEGER DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE prendas(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL,
            categoria_id INTEGER REFERENCES categorias(id) ON DELETE SET NULL,
            publico TEXT DEFAULT '',
            precio REAL DEFAULT 0,
            foto TEXT,
            notas TEXT DEFAULT '',
            creado INTEGER,
            actualizado INTEGER
          )''');
        await db.execute('''
          CREATE TABLE variantes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            prenda_id INTEGER NOT NULL REFERENCES prendas(id) ON DELETE CASCADE,
            color TEXT NOT NULL,
            talla TEXT NOT NULL,
            cantidad INTEGER DEFAULT 0,
            precio REAL
          )''');
        await db.execute(
            'CREATE INDEX idx_var_prenda ON variantes(prenda_id)');
        for (var k = 0; k < categoriasIniciales.length; k++) {
          await db.insert('categorias', {
            'nombre': categoriasIniciales[k][0],
            'icono': categoriasIniciales[k][1],
            'orden': k,
          });
        }
        await _crearVentas(db); // después de prendas (la referencia)
      },
      ),
    );
  }

  static Future<void> _crearAjustes(DatabaseExecutor db) => db.execute(
      'CREATE TABLE IF NOT EXISTS ajustes(clave TEXT PRIMARY KEY, valor TEXT)');

  // prenda_id con SET NULL: si se borra la prenda, la venta (el dinero que
  // entró) se conserva. codigo UNIQUE: la base misma impide duplicados.
  static Future<void> _crearVentas(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ventas(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo TEXT NOT NULL UNIQUE,
        prenda_id INTEGER REFERENCES prendas(id) ON DELETE SET NULL,
        nombre TEXT NOT NULL,
        color TEXT NOT NULL,
        talla TEXT NOT NULL,
        precio REAL NOT NULL,
        fecha INTEGER NOT NULL
      )''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_ventas_fecha ON ventas(fecha)');
  }

  // ---------- Ventas ----------

  /// Registra una venta: baja 1 del stock Y guarda la venta en UNA
  /// transacción. Si el teléfono se cuelga a la mitad, SQLite deshace todo
  /// al reabrir: nunca queda stock bajado sin venta ni venta sin stock.
  /// Devuelve false si el código ya existía (venta repetida) o no hay stock.
  Future<bool> registrarVenta({
    required String codigo,
    required Prenda prenda,
    required Variante variante,
    required double precio,
    DateTime? fecha,
  }) =>
      _db.transaction((tx) async {
        final ya = await tx.query('ventas',
            columns: ['id'], where: 'codigo = ?', whereArgs: [codigo]);
        if (ya.isNotEmpty) return false;
        // "AND cantidad > 0": la condición va dentro del UPDATE, así el
        // stock nunca baja de 0 aunque la pantalla tuviera un dato viejo.
        final cambiadas = await tx.rawUpdate(
            'UPDATE variantes SET cantidad = cantidad - 1 '
            'WHERE id = ? AND cantidad > 0',
            [variante.id]);
        if (cambiadas != 1) return false;
        await tx.insert('ventas', {
          'codigo': codigo,
          'prenda_id': prenda.id,
          'nombre': prenda.nombre,
          'color': variante.color,
          'talla': variante.talla,
          'precio': precio,
          'fecha': (fecha ?? DateTime.now()).millisecondsSinceEpoch,
        });
        await tx.update(
            'prendas', {'actualizado': DateTime.now().millisecondsSinceEpoch},
            where: 'id = ?', whereArgs: [prenda.id]);
        return true;
      });

  /// Ventas desde una fecha (incluida), la más reciente primero.
  Future<List<Venta>> ventas({required DateTime desde}) async {
    final filas = await _db.query('ventas',
        where: 'fecha >= ?',
        whereArgs: [desde.millisecondsSinceEpoch],
        orderBy: 'fecha DESC');
    return filas.map(Venta.desdeFila).toList();
  }

  /// Deshace una venta equivocada: la borra y devuelve la unidad al stock
  /// (si la prenda y esa talla/color todavía existen). También atómico.
  Future<void> anularVenta(Venta v) => _db.transaction((tx) async {
        final borradas =
            await tx.delete('ventas', where: 'id = ?', whereArgs: [v.id]);
        if (borradas != 1 || v.prendaId == null) return;
        await tx.rawUpdate(
            'UPDATE variantes SET cantidad = cantidad + 1 WHERE id = ('
            'SELECT id FROM variantes WHERE prenda_id = ? AND color = ? '
            'AND talla = ? LIMIT 1)',
            [v.prendaId, v.color, v.talla]);
      });

  // ---------- Ajustes (clave -> valor) ----------

  Future<Map<String, String>> leerAjustes() async {
    final filas = await _db.query('ajustes');
    return {for (final f in filas) f['clave'] as String: f['valor'] as String};
  }

  Future<void> guardarAjuste(String clave, String valor) => _db.insert(
      'ajustes', {'clave': clave, 'valor': valor},
      conflictAlgorithm: ConflictAlgorithm.replace);

  // ---------- Categorías ----------

  Future<List<Categoria>> categorias() async {
    final filas = await _db.query('categorias', orderBy: 'orden, nombre');
    return filas.map(Categoria.desdeFila).toList();
  }

  Future<void> crearCategoria(String nombre, String icono) async {
    final r = await _db.rawQuery('SELECT MAX(orden) m FROM categorias');
    final orden = ((r.first['m'] as int?) ?? 0) + 1;
    await _db.insert(
        'categorias', {'nombre': nombre, 'icono': icono, 'orden': orden});
  }

  Future<void> editarCategoria(int id, String nombre, String icono) =>
      _db.update('categorias', {'nombre': nombre, 'icono': icono},
          where: 'id = ?', whereArgs: [id]);

  Future<void> borrarCategoria(int id) =>
      _db.delete('categorias', where: 'id = ?', whereArgs: [id]);

  // ---------- Prendas ----------

  /// Carga TODAS las prendas con sus variantes. Para una tienda (cientos o
  /// pocos miles de prendas) esto cabe de sobra en memoria y deja el
  /// buscador instantáneo, sin consultar la base en cada letra.
  Future<List<Prenda>> prendas(List<Categoria> cats) async {
    final nombresCat = {for (final c in cats) c.id: c.nombre};
    final filas = await _db.query('prendas', orderBy: 'actualizado DESC');
    final varFilas = await _db.query('variantes', orderBy: 'id');
    final porPrenda = <int, List<Variante>>{};
    for (final f in varFilas) {
      porPrenda
          .putIfAbsent(f['prenda_id'] as int, () => [])
          .add(Variante.desdeFila(f));
    }
    return filas.map((f) {
      final pub = (f['publico'] as String? ?? '')
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList();
      final pr = Prenda(
        id: f['id'] as int,
        nombre: f['nombre'] as String,
        categoriaId: f['categoria_id'] as int?,
        publico: pub,
        precio: (f['precio'] as num?)?.toDouble() ?? 0,
        foto: f['foto'] as String?,
        notas: f['notas'] as String? ?? '',
        actualizado: f['actualizado'] as int?,
        variantes: porPrenda[f['id'] as int] ?? [],
      );
      pr.categoriaNombre = nombresCat[pr.categoriaId] ?? '';
      pr.textoBusqueda = textoBusqueda(pr);
      return pr;
    }).toList();
  }

  /// Guarda una prenda nueva o editada junto con sus variantes, en una
  /// transacción: o se guarda todo o no se guarda nada.
  Future<int> guardarPrenda(Prenda pr) async {
    final ahora = DateTime.now().millisecondsSinceEpoch;
    return _db.transaction((tx) async {
      final datos = {
        'nombre': pr.nombre,
        'categoria_id': pr.categoriaId,
        'publico': pr.publico.join(','),
        'precio': pr.precio,
        'foto': pr.foto,
        'notas': pr.notas,
        'actualizado': ahora,
      };
      int id;
      if (pr.id == null) {
        id = await tx.insert('prendas', {...datos, 'creado': ahora});
      } else {
        id = pr.id!;
        await tx.update('prendas', datos, where: 'id = ?', whereArgs: [id]);
        await tx.delete('variantes', where: 'prenda_id = ?', whereArgs: [id]);
      }
      for (final v in pr.variantes) {
        await tx.insert('variantes', {
          'prenda_id': id,
          'color': v.color,
          'talla': v.talla,
          'cantidad': v.cantidad,
          'precio': v.precio,
        });
      }
      return id;
    });
  }

  Future<void> cambiarCantidad(int varianteId, int cantidad) async {
    await _db.update('variantes', {'cantidad': cantidad < 0 ? 0 : cantidad},
        where: 'id = ?', whereArgs: [varianteId]);
  }

  Future<void> tocarPrenda(int prendaId) => _db.update(
      'prendas', {'actualizado': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?', whereArgs: [prendaId]);

  Future<void> borrarPrenda(Prenda pr) async {
    await _db.delete('prendas', where: 'id = ?', whereArgs: [pr.id]);
    final f = archivoFoto(pr.foto);
    if (f != null && f.existsSync()) f.deleteSync();
  }

  File? archivoFoto(String? nombre) =>
      nombre == null ? null : File(p.join(carpetaFotos.path, nombre));

  Future<void> cerrar() => _db.close();
}
