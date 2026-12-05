// PRUEBAS DE CAJA NEGRA — se prueba lo que ve y hace la usuaria, sin mirar
// el código. Técnicas: particiones de equivalencia (casos que "encuentran" y
// que "no encuentran") y valores límite (precio 0, stock 0).
// Los IDs (CN-xx) se usan en docs/PRUEBAS.md.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_tienda/ajustes.dart';
import 'package:inventario_tienda/db.dart';
import 'package:inventario_tienda/pantallas/ajustes_pantalla.dart';
import 'package:inventario_tienda/pantallas/editar.dart';
import 'package:inventario_tienda/pantallas/ficha.dart';
import 'package:inventario_tienda/pantallas/inicio.dart';
import 'package:inventario_tienda/pantallas/ventas_pantalla.dart';

import 'soporte.dart';

void main() {
  late Directory tmp;
  setUp(() async => tmp = await baseDePrueba());
  tearDown(() async => cerrarBase(tmp));

  Future<void> buscar(WidgetTester t, String texto) async {
    await t.enterText(find.byType(TextField).first, texto);
    await t.pumpAndSettle();
  }

  group('Inicio y buscador', () {
    testWidgets('CN-01 muestra las 14 categorías, "Todas" y el total',
        (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      expect(find.text('Categorías'), findsOneWidget);
      expect(find.text('3 prendas'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
      for (final c in ['Faldas', 'Faldas cristianas', 'Chompas', 'Corbatas']) {
        expect(find.text(c), findsWidgets, reason: c);
      }
    });

    testWidgets('CN-02 buscar "falda" muestra solo la falda', (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await buscar(t, 'falda');
      expect(find.text('1 prenda'), findsOneWidget);
      expect(find.text('Falda plisada larga'), findsOneWidget);
      expect(find.text('Chompa navideña'), findsNothing);
    });

    testWidgets('CN-03 "NIÑA" y "nina" dan el mismo resultado (tildes/mayúsc.)',
        (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await buscar(t, 'NIÑA');
      expect(find.text('Chompa navideña'), findsOneWidget);
      await buscar(t, 'nina');
      expect(find.text('Chompa navideña'), findsOneWidget);
      expect(find.text('1 prenda'), findsOneWidget);
    });

    testWidgets('CN-04 "chompa roja" encuentra el color Rojo (género)',
        (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await buscar(t, 'chompa roja');
      expect(find.text('Chompa navideña'), findsOneWidget);
    });

    testWidgets('CN-05 palabra inexistente muestra "No encontré nada"',
        (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await buscar(t, 'zapato');
      expect(find.text('No encontré nada'), findsOneWidget);
      expect(find.text('0 prendas'), findsOneWidget);
    });

    testWidgets('CN-06 filtro "Señor" deja solo prendas de señor', (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await t.tap(find.text('Señor'));
      await t.pumpAndSettle();
      await t.tap(find.text('Todas'));
      await t.pumpAndSettle();
      expect(find.text('Corbata de seda'), findsOneWidget);
      expect(find.text('Chompa navideña'), findsNothing);
      expect(find.text('Falda plisada larga'), findsNothing);
    });

    testWidgets('CN-07 prenda con stock 0 se marca "Agotado" (valor límite)',
        (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await buscar(t, 'corbata');
      expect(find.text('Agotado'), findsOneWidget);
    });

    testWidgets('CN-08 tocar una categoría muestra sus prendas', (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await t.tap(find.text('Chompas'));
      await t.pumpAndSettle();
      expect(find.text('1 prenda'), findsOneWidget);
      expect(find.text('Chompa navideña'), findsOneWidget);
    });

    testWidgets('CN-09 botón limpiar vuelve a las categorías', (t) async {
      tamanoTablet(t);
      await montar(t, const Inicio());
      await buscar(t, 'falda');
      await t.tap(find.byTooltip('Limpiar búsqueda'));
      await t.pumpAndSettle();
      expect(find.text('Categorías'), findsOneWidget);
    });
  });

  group('Registrar prenda', () {
    late List<Categoria> cats;
    final nav = GlobalKey<NavigatorState>();

    Future<void> abrirFormulario(WidgetTester t) async {
      await t.runAsync(() async => cats = await BaseDatos.i.categorias());
      tamanoTablet(t);
      await montar(t, const SizedBox(), nav: nav);
      nav.currentState!.push(MaterialPageRoute(
          builder: (_) => Editar(cats: cats)));
      await t.pumpAndSettle();
    }

    Future<void> tocarVisible(WidgetTester t, Finder f) async {
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
    }

    Finder campo(String etiqueta) => find.widgetWithText(TextField, etiqueta);

    testWidgets('CN-10 guardar sin precio avisa "Falta el precio"', (t) async {
      await abrirFormulario(t);
      await tocarVisible(t, find.text('Faldas'));
      await t.tap(find.text('Guardar'));
      await t.pump();
      expect(find.text('Falta el precio'), findsOneWidget);
    });

    testWidgets('CN-11 precio 0 se rechaza (valor límite inferior)',
        (t) async {
      await abrirFormulario(t);
      await tocarVisible(t, find.text('Faldas'));
      await t.enterText(campo('Precio'), '0');
      await t.tap(find.text('Guardar'));
      await t.pump();
      expect(find.text('Falta el precio'), findsOneWidget);
    });

    testWidgets('CN-12 el precio no acepta letras', (t) async {
      await abrirFormulario(t);
      await t.enterText(campo('Precio'), 'abc12x');
      await t.pump();
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('CN-13 sin nombre ni categoría avisa', (t) async {
      await abrirFormulario(t);
      await t.enterText(campo('Precio'), '50');
      await t.tap(find.text('Guardar'));
      await t.pump();
      expect(find.text('Escribe un nombre o elige una categoría'),
          findsOneWidget);
    });

    testWidgets('CN-14 elegir "Niña" sugiere tallas de niños (2 a 16)',
        (t) async {
      await abrirFormulario(t);
      await tocarVisible(t, find.text('Niña'));
      await t.ensureVisible(find.text('16'));
      expect(find.text('16'), findsOneWidget);
      expect(find.text('XL'), findsNothing);
    });

    testWidgets(
        'CN-15 2 colores × 2 tallas arman 4 celdas; sin nombre se guarda '
        '"Faldas · Rojo" con sus cantidades', (t) async {
      await abrirFormulario(t);
      await tocarVisible(t, find.text('Faldas'));
      await t.enterText(campo('Precio'), '75,5');
      await tocarVisible(t, find.text('Rojo'));
      await tocarVisible(t, find.text('Negro'));
      await tocarVisible(t, find.text('S'));
      await tocarVisible(t, find.text('M'));
      await t.ensureVisible(find.text('Cantidad en stock'));
      await t.pump();
      expect(find.byTooltip('Sumar'), findsNWidgets(4));
      await tocarVisible(t, find.byTooltip('Sumar').first);
      await tocarVisible(t, find.byTooltip('Sumar').first);

      await conBase(t, () async {
        await t.tap(find.text('Guardar'));
      });
      final prendas = <Prenda>[];
      await t.runAsync(() async =>
          prendas.addAll(await BaseDatos.i.prendas(await BaseDatos.i.categorias())));
      final nueva = prendas.firstWhere((p) => p.nombre == 'Faldas · Rojo');
      expect(nueva.precio, 75.5); // coma decimal aceptada
      expect(nueva.variantes.length, 4);
      expect(nueva.stockTotal, 2);
    });
  });

  group('Ficha', () {
    Future<Prenda> chompa(WidgetTester t) async {
      late Prenda p;
      await t.runAsync(() async {
        final cats = await BaseDatos.i.categorias();
        p = (await BaseDatos.i.prendas(cats))
            .firstWhere((x) => x.nombre == 'Chompa navideña');
      });
      return p;
    }

    testWidgets('CN-16 muestra precio grande y stock total', (t) async {
      final p = await chompa(t);
      late List<Categoria> cats;
      await t.runAsync(() async => cats = await BaseDatos.i.categorias());
      tamanoTablet(t);
      await montar(t, Ficha(prenda: p, cats: cats));
      expect(find.text('Bs 85'), findsOneWidget);
      expect(find.text('3'), findsWidgets); // total 2 + 1
      expect(find.text('en stock'), findsOneWidget);
    });

    testWidgets(
        'CN-17 "−" pide el precio, vende con rebaja, baja el stock y el '
        'dashboard muestra la venta', (t) async {
      final p = await chompa(t);
      late List<Categoria> cats;
      await t.runAsync(() async => cats = await BaseDatos.i.categorias());
      tamanoTablet(t);
      await montar(t, Ficha(prenda: p, cats: cats));
      await t.tap(find.byTooltip('Restar uno a Rojo 4'));
      await t.pumpAndSettle();
      expect(find.text('85'), findsOneWidget); // precio ya escrito
      await t.enterText(find.widgetWithText(TextField, 'Precio cobrado'), '80');
      await t.tap(find.text('Vender'));
      await esperarTodo(t);
      expect(find.textContaining('Vendida: Chompa navideña'), findsOneWidget);
      int? enBase;
      await t.runAsync(() async {
        final todas = await BaseDatos.i.prendas(cats);
        enBase = todas
            .firstWhere((x) => x.nombre == 'Chompa navideña')
            .variantes
            .firstWhere((v) => v.color == 'Rojo')
            .cantidad;
      });
      expect(enBase, 1);

      await montar(t, const VentasPantalla());
      expect(find.text('Bs 80'), findsWidgets); // total y detalle
      expect(find.text('1'), findsWidgets); // prendas vendidas
    });

    testWidgets('CN-21 cancelar la venta no cambia nada', (t) async {
      final p = await chompa(t);
      late List<Categoria> cats;
      await t.runAsync(() async => cats = await BaseDatos.i.categorias());
      tamanoTablet(t);
      await montar(t, Ficha(prenda: p, cats: cats));
      await t.tap(find.byTooltip('Restar uno a Rojo 4'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 1)); // libera el controlador
      List<Venta> vs = [];
      await t.runAsync(
          () async => vs = await BaseDatos.i.ventas(desde: DateTime(2000)));
      expect(vs, isEmpty);
    });

    testWidgets('CN-18 con stock 0 el botón "−" está deshabilitado',
        (t) async {
      late Prenda p;
      late List<Categoria> cats;
      await t.runAsync(() async {
        cats = await BaseDatos.i.categorias();
        p = (await BaseDatos.i.prendas(cats))
            .firstWhere((x) => x.nombre == 'Corbata de seda');
      });
      tamanoTablet(t);
      await montar(t, Ficha(prenda: p, cats: cats));
      final boton = t.widget<IconButton>(find.ancestor(
          of: find.byTooltip('Restar uno a Guindo Única'),
          matching: find.byType(IconButton)));
      expect(boton.onPressed, isNull);
    });
  });

  testWidgets(
      'CN-22 regresión: cerrar el diálogo de cantidad no rompe la pantalla',
      (t) async {
    late Prenda p;
    late List<Categoria> cats;
    await t.runAsync(() async {
      cats = await BaseDatos.i.categorias();
      p = (await BaseDatos.i.prendas(cats))
          .firstWhere((x) => x.nombre == 'Chompa navideña');
    });
    tamanoTablet(t);
    await montar(t, Ficha(prenda: p, cats: cats));
    final sem = t.ensureSemantics();
    await t.tap(find.bySemanticsLabel(RegExp('^Rojo talla 4: 2')));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle(); // antes: '_dependents.isEmpty' aquí
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(find.text('Bs 85'), findsOneWidget);
    sem.dispose();
  });

  group('Ajustes', () {
    testWidgets('CN-19 apagar sonidos se guarda en la base', (t) async {
      Ajustes.i.sonidos = true;
      tamanoTablet(t);
      await montar(t, const AjustesPantalla());
      await conBase(t, () async {
        await t.tap(find.text('Sonidos de botones'));
      });
      Map<String, String> m = {};
      await t.runAsync(() async => m = await BaseDatos.i.leerAjustes());
      expect(m['sonidos'], 'no');
      expect(Ajustes.i.sonidos, isFalse);
    });

    testWidgets('CN-20 "Muy grande" agranda el texto de la app', (t) async {
      tamanoTablet(t);
      await montar(t, const AjustesPantalla());
      await conBase(t, () async {
        await t.tap(find.text('Muy grande'));
      });
      expect(Ajustes.i.escalaTexto, 1.3);
      Ajustes.i.escalaTexto = 1.0;
    });
  });
}
