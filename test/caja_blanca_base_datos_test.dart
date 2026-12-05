// PRUEBAS DE CAJA BLANCA — base de datos SQLite.
// Corren en la PC con sqflite_common_ffi, en una carpeta temporal.
// NUNCA tocan la tablet ni el emulador.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_tienda/db.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tmp;
  final db = BaseDatos.i;

  setUpAll(() => sqfliteFfiInit());

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('tienda_test_');
    await db.abrir(carpetaBase: tmp.path, fabrica: databaseFactoryFfi);
  });

  tearDown(() async {
    await db.cerrar();
    await tmp.delete(recursive: true);
  });

  Future<int> nueva({String nombre = 'Falda', double precio = 100}) async {
    final cats = await db.categorias();
    return db.guardarPrenda(Prenda(
      nombre: nombre,
      categoriaId: cats.first.id,
      publico: ['Señora', 'Niña'],
      precio: precio,
      variantes: [
        Variante(color: 'Rojo', talla: 'S', cantidad: 2),
        Variante(color: 'Rojo', talla: 'M', cantidad: 1, precio: 120),
      ],
    ));
  }

  test('CB-26 al crear la base se cargan las 14 categorías iniciales en orden',
      () async {
    final cats = await db.categorias();
    expect(cats.length, 14);
    expect(cats.first.nombre, 'Faldas');
    expect(cats.last.nombre, 'Otros');
  });

  test('CB-27 guardar y leer: la prenda vuelve igual (ida y vuelta)',
      () async {
    await nueva();
    final p = (await db.prendas(await db.categorias())).single;
    expect(p.nombre, 'Falda');
    expect(p.publico, ['Señora', 'Niña']);
    expect(p.categoriaNombre, 'Faldas');
    expect(p.stockTotal, 3);
    expect(p.variantes.last.precio, 120);
    expect(p.textoBusqueda, contains('senora'));
  });

  test('CB-28 editar reemplaza las variantes (no las duplica)', () async {
    final id = await nueva();
    final cats = await db.categorias();
    final p = (await db.prendas(cats)).single;
    p.variantes = [Variante(color: 'Azul', talla: 'L', cantidad: 5)];
    expect(await db.guardarPrenda(p), id);
    final otra = (await db.prendas(cats)).single;
    expect(otra.variantes.length, 1);
    expect(otra.colores, ['Azul']);
  });

  test('CB-29 cambiarCantidad con número negativo guarda 0 (límite)',
      () async {
    await nueva();
    final cats = await db.categorias();
    final v = (await db.prendas(cats)).single.variantes.first;
    await db.cambiarCantidad(v.id!, -3);
    final v2 = (await db.prendas(cats)).single.variantes.first;
    expect(v2.cantidad, 0);
  });

  test('CB-30 borrar prenda borra sus variantes (ON DELETE CASCADE)',
      () async {
    await nueva();
    final cats = await db.categorias();
    await db.borrarPrenda((await db.prendas(cats)).single);
    expect(await db.prendas(cats), isEmpty);
    // Volvemos a crear otra: si las variantes viejas siguieran, aparecerían.
    await nueva(nombre: 'Otra');
    expect((await db.prendas(cats)).single.variantes.length, 2);
  });

  test('CB-31 borrar categoría NO borra prendas: quedan sin categoría',
      () async {
    await nueva();
    final cats = await db.categorias();
    await db.borrarCategoria(cats.first.id);
    final p = (await db.prendas(await db.categorias())).single;
    expect(p.categoriaId, isNull);
    expect(p.categoriaNombre, '');
  });

  test('CB-32 crear y editar categoría', () async {
    await db.crearCategoria('Uniformes', 'corona');
    var cats = await db.categorias();
    final u = cats.last;
    expect(u.nombre, 'Uniformes');
    expect(u.orden, greaterThan(cats[cats.length - 2].orden));
    await db.editarCategoria(u.id, 'Uniformes escolares', 'etiqueta');
    cats = await db.categorias();
    expect(cats.last.nombre, 'Uniformes escolares');
    expect(cats.last.icono, 'etiqueta');
  });

  test('CB-33 ajustes: guardar, sobrescribir y leer', () async {
    expect(await db.leerAjustes(), isEmpty);
    await db.guardarAjuste('sonidos', 'si');
    await db.guardarAjuste('sonidos', 'no');
    expect(await db.leerAjustes(), {'sonidos': 'no'});
  });

  test('CB-34 la base sobrevive a cerrar y volver a abrir (persistencia)',
      () async {
    await nueva(nombre: 'Persistente');
    await db.cerrar();
    await db.abrir();
    final p = await db.prendas(await db.categorias());
    expect(p.single.nombre, 'Persistente');
  });

  test('CB-35 migración v1 -> v3 crea "ajustes" y "ventas" sin perder prendas',
      () async {
    await db.cerrar();
    // Simulamos una tablet con la versión 1 instalada (sin tabla ajustes).
    final ruta = '${tmp.path}${Platform.pathSeparator}tienda.db';
    final v1 = await databaseFactoryFfi.openDatabase(ruta);
    await v1.execute('DROP TABLE ajustes');
    await v1.execute('DROP TABLE ventas');
    await v1.insert('prendas', {'nombre': 'De la v1', 'precio': 50});
    await v1.setVersion(1);
    await v1.close();

    await db.abrir();
    expect(await db.leerAjustes(), isEmpty); // la tabla existe de nuevo
    final p = await db.prendas(await db.categorias());
    expect(p.single.nombre, 'De la v1');
    expect(await db.ventas(desde: DateTime(2000)), isEmpty); // existe
  });

  test('CB-36 carpeta de fotos creada y archivoFoto(null) = null', () async {
    expect(db.carpetaFotos.existsSync(), isTrue);
    expect(db.archivoFoto(null), isNull);
  });

  // ---------- Ventas ----------
  Future<(Prenda, Variante)> rojoS() async {
    final pr = (await db.prendas(await db.categorias())).single;
    return (pr, pr.variantes.firstWhere((v) => v.talla == 'S'));
  }

  test('CB-37 vender baja 1 del stock y la venta persiste al reabrir',
      () async {
    await nueva();
    final (pr, v) = await rojoS();
    expect(await db.registrarVenta(
        codigo: 'a', prenda: pr, variante: v, precio: 90), isTrue);
    await db.cerrar();
    await db.abrir(); // como si la app se cerrara
    final (_, v2) = await rojoS();
    expect(v2.cantidad, 1); // tenía 2
    final ventas = await db.ventas(desde: DateTime(2000));
    expect(ventas.single.precio, 90); // el precio cobrado, no el de lista
    expect(ventas.single.nombre, 'Falda');
  });

  test('CB-38 el mismo código dos veces = una sola venta (cuelgue/doble toque)',
      () async {
    await nueva();
    final (pr, v) = await rojoS();
    final r = await Future.wait([
      for (var k = 0; k < 3; k++)
        db.registrarVenta(codigo: 'x', prenda: pr, variante: v, precio: 100),
    ]);
    expect(r.where((ok) => ok).length, 1);
    expect((await db.ventas(desde: DateTime(2000))).length, 1);
    final (_, v2) = await rojoS();
    expect(v2.cantidad, 1); // bajó UNA vez
  });

  test('CB-39 sin stock no se vende y no queda nada a medias', () async {
    await nueva();
    final (pr, v) = await rojoS();
    await db.cambiarCantidad(v.id!, 0);
    expect(await db.registrarVenta(
        codigo: 'b', prenda: pr, variante: v, precio: 100), isFalse);
    expect(await db.ventas(desde: DateTime(2000)), isEmpty);
  });

  test('CB-40 deshacer devuelve el stock; borrar la prenda conserva la venta',
      () async {
    await nueva();
    var (pr, v) = await rojoS();
    await db.registrarVenta(codigo: '1', prenda: pr, variante: v, precio: 100);
    await db.registrarVenta(codigo: '2', prenda: pr, variante: v, precio: 100);
    final vs = await db.ventas(desde: DateTime(2000));
    await db.anularVenta(vs.first);
    (pr, v) = await rojoS();
    expect(v.cantidad, 1);
    await db.borrarPrenda(pr); // prenda_id -> NULL, el dinero queda
    final quedan = await db.ventas(desde: DateTime(2000));
    expect(quedan.single.prendaId, isNull);
    await db.anularVenta(quedan.single); // sin prenda: solo se borra
    expect(await db.ventas(desde: DateTime(2000)), isEmpty);
  });
}
