// PRUEBAS NO FUNCIONALES (ISO/IEC 25010):
//   - Usabilidad / accesibilidad: guías oficiales de Flutter
//       * androidTapTargetGuideline: toda zona tocable >= 48x48 dp
//       * labeledTapTargetGuideline: todo botón tiene etiqueta (TalkBack)
//       * textContrastGuideline: contraste de texto WCAG AA (4,5:1)
//   - Eficiencia de desempeño: el buscador con 5.000 prendas.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_tienda/db.dart';
import 'package:inventario_tienda/pantallas/ajustes_pantalla.dart';
import 'package:inventario_tienda/pantallas/editar.dart';
import 'package:inventario_tienda/pantallas/ficha.dart';
import 'package:inventario_tienda/pantallas/inicio.dart';

import 'soporte.dart';

void main() {
  group('Accesibilidad', () {
    late Directory tmp;
    setUp(() async => tmp = await baseDePrueba());
    tearDown(() async => cerrarBase(tmp));

    Future<void> revisar(WidgetTester t, Widget pantalla) async {
      tamanoTablet(t);
      final h = t.ensureSemantics();
      await montar(t, pantalla);
      await t.pumpAndSettle();
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      h.dispose();
    }

    testWidgets('NF-01 Inicio: botones >= 48 dp y con etiqueta',
        (t) async => revisar(t, const Inicio()));

    testWidgets('NF-02 Ficha: botones >= 48 dp y con etiqueta', (t) async {
      late Prenda p;
      late List<Categoria> cats;
      await t.runAsync(() async {
        cats = await BaseDatos.i.categorias();
        p = (await BaseDatos.i.prendas(cats)).first;
      });
      await revisar(t, Ficha(prenda: p, cats: cats));
    });

    testWidgets('NF-03 Formulario: botones >= 48 dp y con etiqueta',
        (t) async {
      late List<Categoria> cats;
      await t.runAsync(() async => cats = await BaseDatos.i.categorias());
      await revisar(t, Editar(cats: cats));
    });

    testWidgets('NF-04 Ajustes: botones >= 48 dp y con etiqueta',
        (t) async => revisar(t, const AjustesPantalla()));

    testWidgets('NF-05 Contraste de texto WCAG AA en el inicio', (t) async {
      tamanoTablet(t);
      final h = t.ensureSemantics();
      await montar(t, const Inicio());
      await t.pumpAndSettle();
      await expectLater(t, meetsGuideline(textContrastGuideline));
      h.dispose();
    });
  });

  group('Eficiencia', () {
    test('NF-06 buscar entre 5.000 prendas tarda menos de 50 ms', () {
      const colores = ['Rojo', 'Azul', 'Negro', 'Blanco', 'Verde', 'Rosado'];
      const tipos = ['Falda', 'Chompa', 'Camisa', 'Pantalón', 'Vestido'];
      final prendas = List.generate(5000, (i) {
        final p = Prenda(
          nombre: '${tipos[i % 5]} modelo $i',
          publico: [i % 3 == 0 ? 'Señora' : 'Niña'],
          variantes: [
            for (final t in ['S', 'M', 'L'])
              Variante(color: colores[i % 6], talla: t, cantidad: i % 4),
          ],
        );
        p.textoBusqueda = textoBusqueda(p);
        return p;
      });

      final reloj = Stopwatch()..start();
      const repeticiones = 20;
      var encontradas = 0;
      for (var k = 0; k < repeticiones; k++) {
        encontradas = filtrarPrendas(prendas,
                texto: 'chompa roja talla m', publico: 'Señora')
            .length;
      }
      reloj.stop();
      final msPorBusqueda = reloj.elapsedMicroseconds / repeticiones / 1000;
      // ignore: avoid_print
      print('NF-06: ${msPorBusqueda.toStringAsFixed(2)} ms por búsqueda, '
          '$encontradas resultados');
      expect(encontradas, greaterThan(0));
      expect(msPorBusqueda, lessThan(50));
    });
  });
}
